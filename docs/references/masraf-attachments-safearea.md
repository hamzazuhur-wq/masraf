# Masraf research: private attachments and bottom-sheet safe area

## Sources

- Supabase Flutter `createSignedUrl` (primary):
  https://supabase.com/docs/reference/dart/file-buckets-createsignedurl
- Flutter Material API (primary):
  https://api.flutter.dev/flutter/material/
- Supabase image transformations, including signed URLs:
  https://supabase.com/docs/guides/storage/serving/image-transformations

## Findings

1. The `receipts` bucket is private, so the app should not rely on `getPublicUrl` for viewing. It should derive the object path and call `storage.from('receipts').createSignedUrl(path, expiresIn)` when the user opens an attachment.
2. The signed URL is temporary and does not expose the bucket publicly. The app should request a new URL whenever the user opens the file.
3. The attachment UI should route images/PDFs to in-app viewers and other file types to an external viewer using the signed URL.
4. A modal bottom sheet should respect safe-area/view-inset space. Because Masraf has a persistent bottom navigation bar, the sheet content also needs explicit bottom padding for that bar; otherwise action buttons can be covered.
5. Validation must cover both keyboard-open and scrolled states.

## Recommended implementation order

1. Add a small attachment-path normalizer for stored paths and legacy public URLs.
2. Add a signed-URL resolver for the private `receipts` bucket.
3. Make the attachment card's filename/preview action open the resolver.
4. Add bottom padding/view-inset handling to the transaction sheet without changing auth or navigation.
5. Analyze, build, then test on-device with a real image/PDF and keyboard/scrolled sheet states.

## Unverified until device test

- Whether a bank app shares a local file, URL, or text.
- Whether a specific device has an external viewer for XLSX/DOCX.
- Exact pixel height of Masraf's custom bottom navigation bar.
