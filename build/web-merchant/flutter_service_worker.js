'use strict';
const MANIFEST = 'flutter-app-manifest';
const TEMP = 'flutter-temp-cache';
const CACHE_NAME = 'flutter-app-cache';

const RESOURCES = {"canvaskit/skwasm.wasm": "7e5f3afdd3b0747a1fd4517cea239898",
"canvaskit/canvaskit.js.symbols": "a3c9f77715b642d0437d9c275caba91e",
"canvaskit/skwasm_heavy.js.symbols": "0755b4fb399918388d71b59ad390b055",
"canvaskit/skwasm_heavy.js": "740d43a6b8240ef9e23eed8c48840da4",
"canvaskit/canvaskit.wasm": "9b6a7830bf26959b200594729d73538e",
"canvaskit/skwasm.js.symbols": "3a4aadf4e8141f284bd524976b1d6bdc",
"canvaskit/skwasm_heavy.wasm": "b0be7910760d205ea4e011458df6ee01",
"canvaskit/canvaskit.js": "8331fe38e66b3a898c4f37648aaf7ee2",
"canvaskit/chromium/canvaskit.js.symbols": "e2d09f0e434bc118bf67dae526737d07",
"canvaskit/chromium/canvaskit.wasm": "a726e3f75a84fcdf495a15817c63a35d",
"canvaskit/chromium/canvaskit.js": "a80c765aaa8af8645c9fb1aae53f9abf",
"canvaskit/skwasm.js": "8060d46e9a4901ca9991edd3a26be4f0",
"favicon.png": "dd37e3b4bb916a81dda1e1efc7751423",
"main.dart.js": "14a94a9f9d5ce1e11dcdbb2d07464b21",
"version.json": "d7b9a88cce57551ce2a0e7c48a850e88",
"assets/assets/images/plenorhub_logo_with_name.png": "de81c3b2eeb927effb661b539ef2ded6",
"assets/assets/images/plenorhub_logo_with_name_dark.png": "0c2fb32f3e15cf8b5cbfcaa244cfa842",
"assets/assets/images/plenorhub_logo_dark.png": "4a3b988e0f3707a4decf6337b391ff7a",
"assets/assets/images/plenorhub_logo.png": "4863ee1b6205d3f2e894fa822be6d03e",
"assets/l10n/en.json": "e198b723d0a779ab31a586d9ae2f3868",
"assets/l10n/zh.json": "8c11d5f5ef951c1e099c05159a3386fe",
"assets/packages/cupertino_icons/assets/CupertinoIcons.ttf": "33b7d9392238c04c131b6ce224e13711",
"assets/fonts/MaterialIcons-Regular.otf": "8b2648b579f089b20e4218356b3d60ae",
"assets/NOTICES": "b92b5c189ba6b3d239207792b22da015",
"assets/AssetManifest.bin": "a062613e727b4899b0e2a1dd9d80dcab",
"assets/shaders/ink_sparkle.frag": "ecc85a2e95f5e9f53123dcaf8cb9b6ce",
"assets/shaders/stretch_effect.frag": "40d68efbbf360632f614c731219e95f0",
"assets/AssetManifest.bin.json": "88e40057d57ef2126a2a337f7c97c2bc",
"assets/FontManifest.json": "dc3d03800ccca4601324923c0b1d6d57",
"index.html": "647cac780c9e65bcdfffc1cdfec30914",
"/": "647cac780c9e65bcdfffc1cdfec30914",
"flutter.js": "24bc71911b75b5f8135c949e27a2984e",
"icons/Icon-192.png": "b8e9df2cab9db0a32636f473004ba839",
"icons/Icon-maskable-192.png": "43167ace97cf605c761b1be936daabf8",
"icons/Icon-512.png": "5804b6599f5f9be923372c41874d1a5c",
"flutter_bootstrap.js": "bc75f02f36660f8d2e3d206fb06a5c2f",
"manifest.json": "09b97359e16fc267ffd37edfebb00a24",
"web/canvaskit/skwasm.wasm": "7e5f3afdd3b0747a1fd4517cea239898",
"web/canvaskit/canvaskit.js.symbols": "a3c9f77715b642d0437d9c275caba91e",
"web/canvaskit/skwasm_heavy.js.symbols": "0755b4fb399918388d71b59ad390b055",
"web/canvaskit/skwasm_heavy.js": "740d43a6b8240ef9e23eed8c48840da4",
"web/canvaskit/canvaskit.wasm": "9b6a7830bf26959b200594729d73538e",
"web/canvaskit/skwasm.js.symbols": "3a4aadf4e8141f284bd524976b1d6bdc",
"web/canvaskit/skwasm_heavy.wasm": "b0be7910760d205ea4e011458df6ee01",
"web/canvaskit/canvaskit.js": "8331fe38e66b3a898c4f37648aaf7ee2",
"web/canvaskit/chromium/canvaskit.js.symbols": "e2d09f0e434bc118bf67dae526737d07",
"web/canvaskit/chromium/canvaskit.wasm": "a726e3f75a84fcdf495a15817c63a35d",
"web/canvaskit/chromium/canvaskit.js": "a80c765aaa8af8645c9fb1aae53f9abf",
"web/canvaskit/skwasm.js": "8060d46e9a4901ca9991edd3a26be4f0",
"web/favicon.png": "dd37e3b4bb916a81dda1e1efc7751423",
"web/main.dart.js": "d69babcb20178bbffb220dc25c6a0071",
"web/version.json": "d7b9a88cce57551ce2a0e7c48a850e88",
"web/assets/assets/images/plenorhub_logo_with_name.png": "de81c3b2eeb927effb661b539ef2ded6",
"web/assets/assets/images/plenorhub_logo_with_name_dark.png": "0c2fb32f3e15cf8b5cbfcaa244cfa842",
"web/assets/assets/images/plenorhub_logo_dark.png": "4a3b988e0f3707a4decf6337b391ff7a",
"web/assets/assets/images/plenorhub_logo.png": "4863ee1b6205d3f2e894fa822be6d03e",
"web/assets/l10n/en.json": "e198b723d0a779ab31a586d9ae2f3868",
"web/assets/l10n/zh.json": "8c11d5f5ef951c1e099c05159a3386fe",
"web/assets/packages/cupertino_icons/assets/CupertinoIcons.ttf": "33b7d9392238c04c131b6ce224e13711",
"web/assets/fonts/MaterialIcons-Regular.otf": "8b2648b579f089b20e4218356b3d60ae",
"web/assets/NOTICES": "b92b5c189ba6b3d239207792b22da015",
"web/assets/AssetManifest.bin": "a062613e727b4899b0e2a1dd9d80dcab",
"web/assets/shaders/ink_sparkle.frag": "ecc85a2e95f5e9f53123dcaf8cb9b6ce",
"web/assets/shaders/stretch_effect.frag": "40d68efbbf360632f614c731219e95f0",
"web/assets/AssetManifest.bin.json": "88e40057d57ef2126a2a337f7c97c2bc",
"web/assets/FontManifest.json": "dc3d03800ccca4601324923c0b1d6d57",
"web/index.html": "647cac780c9e65bcdfffc1cdfec30914",
"web/flutter.js": "24bc71911b75b5f8135c949e27a2984e",
"web/icons/Icon-192.png": "b8e9df2cab9db0a32636f473004ba839",
"web/icons/Icon-maskable-192.png": "43167ace97cf605c761b1be936daabf8",
"web/icons/Icon-512.png": "5804b6599f5f9be923372c41874d1a5c",
"web/flutter_bootstrap.js": "bc75f02f36660f8d2e3d206fb06a5c2f",
"web/manifest.json": "09b97359e16fc267ffd37edfebb00a24"};
// The application shell files that are downloaded before a service worker can
// start.
const CORE = ["main.dart.js",
"index.html",
"flutter_bootstrap.js",
"assets/AssetManifest.bin.json",
"assets/FontManifest.json"];

// During install, the TEMP cache is populated with the application shell files.
self.addEventListener("install", (event) => {
  self.skipWaiting();
  return event.waitUntil(
    caches.open(TEMP).then((cache) => {
      return cache.addAll(
        CORE.map((value) => new Request(value, {'cache': 'reload'})));
    })
  );
});
// During activate, the cache is populated with the temp files downloaded in
// install. If this service worker is upgrading from one with a saved
// MANIFEST, then use this to retain unchanged resource files.
self.addEventListener("activate", function(event) {
  return event.waitUntil(async function() {
    try {
      var contentCache = await caches.open(CACHE_NAME);
      var tempCache = await caches.open(TEMP);
      var manifestCache = await caches.open(MANIFEST);
      var manifest = await manifestCache.match('manifest');
      // When there is no prior manifest, clear the entire cache.
      if (!manifest) {
        await caches.delete(CACHE_NAME);
        contentCache = await caches.open(CACHE_NAME);
        for (var request of await tempCache.keys()) {
          var response = await tempCache.match(request);
          await contentCache.put(request, response);
        }
        await caches.delete(TEMP);
        // Save the manifest to make future upgrades efficient.
        await manifestCache.put('manifest', new Response(JSON.stringify(RESOURCES)));
        // Claim client to enable caching on first launch
        self.clients.claim();
        return;
      }
      var oldManifest = await manifest.json();
      var origin = self.location.origin;
      for (var request of await contentCache.keys()) {
        var key = request.url.substring(origin.length + 1);
        if (key == "") {
          key = "/";
        }
        // If a resource from the old manifest is not in the new cache, or if
        // the MD5 sum has changed, delete it. Otherwise the resource is left
        // in the cache and can be reused by the new service worker.
        if (!RESOURCES[key] || RESOURCES[key] != oldManifest[key]) {
          await contentCache.delete(request);
        }
      }
      // Populate the cache with the app shell TEMP files, potentially overwriting
      // cache files preserved above.
      for (var request of await tempCache.keys()) {
        var response = await tempCache.match(request);
        await contentCache.put(request, response);
      }
      await caches.delete(TEMP);
      // Save the manifest to make future upgrades efficient.
      await manifestCache.put('manifest', new Response(JSON.stringify(RESOURCES)));
      // Claim client to enable caching on first launch
      self.clients.claim();
      return;
    } catch (err) {
      // On an unhandled exception the state of the cache cannot be guaranteed.
      console.error('Failed to upgrade service worker: ' + err);
      await caches.delete(CACHE_NAME);
      await caches.delete(TEMP);
      await caches.delete(MANIFEST);
    }
  }());
});
// The fetch handler redirects requests for RESOURCE files to the service
// worker cache.
self.addEventListener("fetch", (event) => {
  if (event.request.method !== 'GET') {
    return;
  }
  var origin = self.location.origin;
  var key = event.request.url.substring(origin.length + 1);
  // Redirect URLs to the index.html
  if (key.indexOf('?v=') != -1) {
    key = key.split('?v=')[0];
  }
  if (event.request.url == origin || event.request.url.startsWith(origin + '/#') || key == '') {
    key = '/';
  }
  // If the URL is not the RESOURCE list then return to signal that the
  // browser should take over.
  if (!RESOURCES[key]) {
    return;
  }
  // If the URL is the index.html, perform an online-first request.
  if (key == '/') {
    return onlineFirst(event);
  }
  event.respondWith(caches.open(CACHE_NAME)
    .then((cache) =>  {
      return cache.match(event.request).then((response) => {
        // Either respond with the cached resource, or perform a fetch and
        // lazily populate the cache only if the resource was successfully fetched.
        return response || fetch(event.request).then((response) => {
          if (response && Boolean(response.ok)) {
            cache.put(event.request, response.clone());
          }
          return response;
        });
      })
    })
  );
});
self.addEventListener('message', (event) => {
  // SkipWaiting can be used to immediately activate a waiting service worker.
  // This will also require a page refresh triggered by the main worker.
  if (event.data === 'skipWaiting') {
    self.skipWaiting();
    return;
  }
  if (event.data === 'downloadOffline') {
    downloadOffline();
    return;
  }
});
// Download offline will check the RESOURCES for all files not in the cache
// and populate them.
async function downloadOffline() {
  var resources = [];
  var contentCache = await caches.open(CACHE_NAME);
  var currentContent = {};
  for (var request of await contentCache.keys()) {
    var key = request.url.substring(origin.length + 1);
    if (key == "") {
      key = "/";
    }
    currentContent[key] = true;
  }
  for (var resourceKey of Object.keys(RESOURCES)) {
    if (!currentContent[resourceKey]) {
      resources.push(resourceKey);
    }
  }
  return contentCache.addAll(resources);
}
// Attempt to download the resource online before falling back to
// the offline cache.
function onlineFirst(event) {
  return event.respondWith(
    fetch(event.request).then((response) => {
      return caches.open(CACHE_NAME).then((cache) => {
        cache.put(event.request, response.clone());
        return response;
      });
    }).catch((error) => {
      return caches.open(CACHE_NAME).then((cache) => {
        return cache.match(event.request).then((response) => {
          if (response != null) {
            return response;
          }
          throw error;
        });
      });
    })
  );
}
