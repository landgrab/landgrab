# File Uploads / Image Attachments

Landgrab supports uploading images for attaching to posts, including a media library (below) for inserting images into a post's text. This feature uses [Active Storage](https://guides.rubyonrails.org/active_storage_overview.html) (bundled with Ruby on Rails) for managing file uploads.

Files are stored in a cloud storage service which means this needs configuring within landgrab before anything can be uploaded.

## Set up Cloudinary

We'll use [Cloudinary](https://cloudinary.com/) for hosting our files, although the implementation can generically support swapping this out for an alternative (such as [Cloudflare R2](https://www.cloudflare.com/en-gb/developer-platform/products/r2/) with a small amount of configuration required).

Note: We do not use Cloudinary's native image processing capabilities; we only use the service for storage. Image manipulation (for example, to create "thumbnail" variants of images) is done within landgrab.

You'll need an account on Cloudinary and will need to set the following environment variables;
- set `CLOUDINARY_URL` to the authentication url provided in your Cloudinary dashboard.
- set `ACTIVE_STORAGE_SERVICE_PROVIDER` to "Cloudinary" so the system knows which configuration to use.

## Or set up S3-compatible storage

To use AWS S3 (or a compatible service such as Cloudflare R2) instead, set;
- `ACTIVE_STORAGE_SERVICE_PROVIDER` to "s3".
- `ACTIVE_STORAGE_S3_ACCESS_KEY_ID`, `ACTIVE_STORAGE_S3_SECRET_ACCESS_KEY`, `ACTIVE_STORAGE_S3_BUCKET_NAME` and `ACTIVE_STORAGE_S3_REGION`.
- `ACTIVE_STORAGE_S3_ENDPOINT` for services other than AWS.

Files are served by public URL (see `config/storage/production.yml`), so the bucket must allow public reads. These S3 settings are only read in production.

## Serve files through a CDN

By default, a page links to an app URL which redirects to the file on the storage provider. The provider may well serve the file from its own CDN, but every image on a page still costs a request to the app, as the redirect is only cached for a few minutes.

Setting `ACTIVE_STORAGE_PROXY` to "true" changes these links so that the app serves the files itself, marked as cacheable for a year. With a CDN in front of the whole site, the app is then only asked for a file when the CDN doesn't already hold it. (Without a CDN, leave it unset: it would mean every file passing through the app.)

To set this up with Cloudflare and Heroku, on your own domain (a `herokuapp.com` address can't go behind your Cloudflare account):

1. Add the domain to the app (`heroku domains:add www.example.com`), and note the `herokudns.com` target it gives. If the domain is already added, `heroku domains` shows its target.
2. Set Cloudflare's SSL/TLS encryption mode to "Full (strict)". Avoid "Flexible", which doesn't encrypt traffic between Cloudflare and the app.
3. In Cloudflare's DNS settings, add a proxied (orange cloud) `CNAME` record from your domain to that target, or switch the existing record to proxied.
4. Give Heroku a certificate, as Heroku [advises against](https://devcenter.heroku.com/articles/automated-certificate-management) its automatic certificates behind Cloudflare: create an [Origin CA certificate](https://developers.cloudflare.com/ssl/origin-configuration/origin-ca/) in Cloudflare and add it with `heroku certs:add server.pem server.key` (or `heroku certs:update` if you've added one before). This replaces Heroku's automatic certificate. Do it after step 3, as only Cloudflare trusts an Origin CA certificate, so visitors reaching Heroku directly would see an error.
5. Set `APP_DOMAIN` to your domain, and `ACTIVE_STORAGE_PROXY` to "true".

No cache rules are needed: Cloudflare [caches images by default](https://developers.cloudflare.com/cache/concepts/default-cache-behavior/), going by the extension in their URL, and doesn't cache pages. To check, request an image twice and look for `cf-cache-status: HIT` in the response headers.

Anyone with a file's URL can see it, with or without this setting, and a CDN may keep a copy for a while after the file is removed from the site.

### Links saved in text

Text refers to uploaded files by relative links, such as `/rails/active_storage/blobs/redirect/...`, which are switched to the proxied form when the page or email is rendered. Text saved before this was the case holds full links, which keep working but skip the CDN. To list them, and then make them relative:

```sh
bin/rails images:relativise_links
bin/rails images:relativise_links APPLY=1
```

## Development

Uploads are switched off unless `ACTIVE_STORAGE_SERVICE_PROVIDER` is set, and there is no option to store them on local disk: to try uploads in development, use Cloudinary.

## Add Image Processing Dependencies

In order to generate thumbnails, the server requires a few dependencies (details [here](https://guides.rubyonrails.org/active_storage_overview.html#requirements)).

In the docker setup, we install [libvips](https://github.com/libvips/libvips).

Dependencies are detected/integrated by the `image_processing` gem.

## Media library

Admins write post text in a Markdown editor ([Toast UI Editor](https://github.com/nhn/tui.editor), loaded from its CDN) that opens in Markdown mode; WYSIWYG mode is opt-in via the switch under the editor.

Any Markdown textarea can become one of these editors: make it with `markdown_text_area` (`MarkdownEditorHelper`) and render `admin/shared/markdown_editors` once in the form. The editor's `type` decides its toolbar, which only offers what the text can show: `:full` for text shown on the site, and `:email` for text that also goes into emails (only what `EmailMarkdownService` supports, and Markdown mode only). Each editor has a Write/Preview tab pair, and starts at the field's `min_height`, growing with its text. Its toolbar's fullscreen button (or Esc to leave) covers the page with the editor, side by side with its preview, and, if the form has a media library, a drawer holding the library's images. Note that WYSIWYG mode drops raw HTML blocks, so use Markdown mode for text that contains them.

Below the editors is the record's image library, a collapsed "Image library (n)" panel that opens when an image is added:

- Images are added immediately (`Admin::MediaImagesController`), before the record is saved, and stay unattached until it is saved with their signed ids. An image is either an uploaded file or an external URL, which the server downloads into storage (`ImageDownloadService`) rather than linking to it.
- Every way of adding an image (the library's file input and URL field, the editor's image button, and pasting or dropping a file) goes through one client-side function, then inserts the image at the cursor. The image button's "Description" becomes the image's alt text. `PurgeUnattachedBlobsJob` runs daily and removes unattached uploads (never attached, or since removed from a record) which were uploaded more than two days ago.
- Each image's alt text lives in its blob's `custom_metadata` and defaults to a cleaned-up version of the file name. Editing it in the library saves it straight away.
- Dragging an image into the text, or using its Insert button, adds Markdown for the `web` variant (`![alt](url)`). Ticking "Link to full size" wraps that in a link to the original image.
- Removing an image whose URL is still in the text asks for confirmation first.

A record gets a library by including `MediaLibrary` (posts, bulletins, projects, plots and teams do), permitting `images: []` in its admin controller, and rendering `admin/shared/markdown_editors` with `library: record` in its form. Each record's library is its own: an image added to a plot isn't in the library of its project.
