package com.bebegimvebiz.app

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Base64
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject
import java.math.BigInteger
import java.net.HttpURLConnection
import java.net.URL
import java.security.AlgorithmParameters
import java.security.KeyFactory
import java.security.Signature
import java.security.spec.ECGenParameterSpec
import java.security.spec.ECParameterSpec
import java.security.spec.ECPrivateKeySpec

/**
 * Eşin iPhone'una gidecek hatırlatmaları zamanı gelince gönderir.
 * İçerik uygulama açıkken Dart tarafında şifrelenir (itme.dart); burada yalnızca
 * kimlik belgesi imzalanıp istek yapılır. Uygulama kapalıyken de çalışır.
 */
class Itme : BroadcastReceiver() {
    override fun onReceive(c: Context, i: Intent) {
        val app = c.applicationContext
        if (i.action != GONDER) {
            kur(app)
            return
        }
        val r = goAsync()
        Thread {
            try {
                gonder(app)
            } catch (e: Exception) {
                Log.w(ETIKET, "gönderilemedi: $e")
            } finally {
                r.finish()
            }
        }.start()
    }

    companion object {
        private const val ETIKET = "Itme"
        private const val GONDER = "com.bebegimvebiz.app.ITME"
        private const val GEC = 2 * 3600_000L
        private const val YENIDEN = 5 * 60_000L

        private fun depo(c: Context) = c.getSharedPreferences("itme", Context.MODE_PRIVATE)

        @Synchronized
        fun planla(c: Context, json: String) {
            depo(c).edit().putString("plan", json).commit()
            kur(c)
        }

        private fun plan(c: Context): JSONObject? = depo(c).getString("plan", null)?.let { JSONObject(it) }

        /** En yakın hatırlatma için tek bir uyandırma kurar. */
        private fun kur(c: Context, enErken: Long = 0) {
            val niyet = PendingIntent.getBroadcast(c, 7301, Intent(c, Itme::class.java).setAction(GONDER), PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            val am = c.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            val l = plan(c)?.optJSONArray("l") ?: JSONArray()
            val ilk = (0 until l.length()).minOfOrNull { l.getJSONObject(it).getLong("t") }
            if (ilk == null) am.cancel(niyet) else am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, maxOf(ilk, enErken, System.currentTimeMillis() + 1000), niyet)
        }

        private fun gonder(c: Context) {
            val p = plan(c) ?: return
            val an = System.currentTimeMillis()
            val l = p.getJSONArray("l")
            val biten = HashSet<String>()
            var hata = false
            for (n in 0 until l.length()) {
                val h = l.getJSONObject(n)
                val t = h.getLong("t")
                if (t > an + 1000) continue
                val gecti = an - t > GEC
                val ok = gecti || try {
                    yolla(p, h)
                } catch (e: Exception) {
                    Log.w(ETIKET, "bağlantı yok: $e")
                    false
                }
                if (ok) biten.add(kimlik(h)) else hata = true
            }
            // Bu arada uygulama yeni plan yazmış olabilir: güncel plandan yalnızca gidenler çıkarılır.
            synchronized(this) {
                val y = plan(c) ?: return
                val kalan = JSONArray()
                val yl = y.getJSONArray("l")
                for (n in 0 until yl.length()) if (kimlik(yl.getJSONObject(n)) !in biten) kalan.put(yl.getJSONObject(n))
                depo(c).edit().putString("plan", y.put("l", kalan).toString()).commit()
                kur(c, if (hata) an + YENIDEN else 0)
            }
        }

        private fun kimlik(h: JSONObject) = "${h.getString("i")}|${h.getLong("t")}|${h.getString("u")}"

        /** true: bitti (ulaştı ya da abonelik artık geçersiz), false: yeniden denenecek. */
        private fun yolla(p: JSONObject, h: JSONObject): Boolean {
            val b = Base64.decode(h.getString("g"), Base64.DEFAULT)
            val u = URL(h.getString("u")).openConnection() as HttpURLConnection
            try {
                u.requestMethod = "POST"
                u.connectTimeout = 4000
                u.readTimeout = 4000
                u.doOutput = true
                u.setFixedLengthStreamingMode(b.size)
                u.setRequestProperty("TTL", "7200")
                u.setRequestProperty("Urgency", "high")
                u.setRequestProperty("Content-Encoding", "aes128gcm")
                u.setRequestProperty("Content-Type", "application/octet-stream")
                u.setRequestProperty("Authorization", "vapid t=${belge(h.getString("a"), p.getString("s"), p.getString("d"))}, k=${p.getString("k")}")
                u.outputStream.use { it.write(b) }
                val s = u.responseCode
                Log.i(ETIKET, "gönderildi: $s")
                return s < 500 && s != 429
            } finally {
                u.disconnect()
            }
        }

        private const val B64 = Base64.URL_SAFE or Base64.NO_PADDING or Base64.NO_WRAP

        private fun belge(alici: String, sahip: String, d: String): String {
            val bas = Base64.encodeToString("""{"typ":"JWT","alg":"ES256"}""".toByteArray(), B64)
            val ic = JSONObject().put("aud", alici).put("exp", System.currentTimeMillis() / 1000 + 12 * 3600).put("sub", sahip)
            // JSONObject eğik çizgileri kaçırır; geçerli JSON'dur, imza da bu metin üzerinden atılır.
            val govde = "$bas.${Base64.encodeToString(ic.toString().toByteArray(), B64)}"
            val egri = AlgorithmParameters.getInstance("EC").apply { init(ECGenParameterSpec("secp256r1")) }.getParameterSpec(ECParameterSpec::class.java)
            val k = KeyFactory.getInstance("EC").generatePrivate(ECPrivateKeySpec(BigInteger(1, Base64.decode(d, B64)), egri))
            val der = Signature.getInstance("SHA256withECDSA").run {
                initSign(k)
                update(govde.toByteArray())
                sign()
            }
            return "$govde.${Base64.encodeToString(ham(der), B64)}"
        }

        /** DER imzasını (r, s) 64 baytlık düz biçime çevirir. */
        private fun ham(der: ByteArray): ByteArray {
            val o = ByteArray(64)
            var i = 2
            for (n in 0..1) {
                val boy = der[i + 1].toInt()
                val v = der.copyOfRange(i + 2, i + 2 + boy).dropWhile { it == 0.toByte() }.toByteArray()
                v.copyInto(o, 32 * (n + 1) - v.size)
                i += 2 + boy
            }
            return o
        }
    }
}
