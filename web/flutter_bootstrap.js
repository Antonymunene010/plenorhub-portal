{{flutter_js}}
{{flutter_build_config}}

(async function () {
  try {
    if ('serviceWorker' in navigator) {
      const registrations = await navigator.serviceWorker.getRegistrations();
      for (const registration of registrations) {
        await registration.unregister();
      }
    }

    if ('caches' in window) {
      const cacheKeys = await caches.keys();
      await Promise.all(
        cacheKeys
          .filter((key) => key.startsWith('flutter-') || key.includes('manifest'))
          .map((key) => caches.delete(key))
      );
    }
  } catch (error) {
    console.warn('Flutter web cache reset failed:', error);
  }

  await _flutter.loader.load({
    serviceWorkerSettings: null,
  });
})();
