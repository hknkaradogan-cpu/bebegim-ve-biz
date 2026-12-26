{{flutter_js}}
{{flutter_build_config}}

// Başlatma index.html'dedir: iPhone'da önce ana ekrana ekleme adımları gösterilir.
window.bbBasla = function () {
  return _flutter.loader.load({
    onEntrypointLoaded: async function (m) {
      (await m.initializeEngine()).runApp();
    }
  });
};
