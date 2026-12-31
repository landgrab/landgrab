# Serve uploaded files through the app, cached by a CDN

Status: accepted

Uploaded files are stored with a provider (such as Cloudinary) which has its own CDN, but with `ACTIVE_STORAGE_PROXY` set we stream them through the app and rely on a CDN in front of the whole site to cache them. The aim is to stop image requests reaching the app, which linking to the usual redirect URLs can't do.

We rejected linking pages straight to the provider. It needs no extra service, but image variants are generated the first time they are requested, so they would have to be generated at upload (and for existing images) or while rendering pages, and it ties pages more closely to one provider.

Saved text holds relative links in the redirect form, switched to the proxied form when rendered, so that the setting can be turned on or off, and the domain changed, without rewriting text again.
