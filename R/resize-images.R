# Shrink oversized photos before the site is built.
# Runs automatically before every render (see `pre-render` in _quarto.yml),
# both on GitHub and when you render/preview in RStudio.
#
# Any JPG/PNG wider or taller than `max_px`, or larger than `max_kb`, is:
#   - rotated to match the camera's orientation tag,
#   - scaled down to fit within max_px × max_px,
#   - stripped of metadata (including GPS location from phones),
#   - saved back to the same file name.
# Images already small enough are left alone, so it's quick after the first run.
# When run in RStudio this edits your local copies — commit the smaller files.

max_px  <- 1800
max_kb  <- 700
quality <- 82
folders <- c("images", "news", "people")

if (!requireNamespace("magick", quietly = TRUE)) {
  message("resize-images: package 'magick' not installed; skipping (install.packages('magick')).")
  quit(save = "no", status = 0)
}

files <- list.files(folders, pattern = "\\.(jpe?g|png)$", recursive = TRUE,
                    full.names = TRUE, ignore.case = TRUE)
files <- files[!grepl("(^|/)_site/", files)]

n_done <- 0
for (f in files) {
  size_kb <- file.size(f) / 1024
  img <- tryCatch(magick::image_read(f), error = function(e) NULL)
  if (is.null(img)) next
  info <- magick::image_info(img)
  if (max(info$width, info$height) <= max_px && size_kb <= max_kb) next

  img <- magick::image_orient(img)
  img <- magick::image_scale(img, paste0(max_px, "x", max_px, ">"))
  img <- magick::image_strip(img)
  is_png <- grepl("\\.png$", f, ignore.case = TRUE)
  magick::image_write(img, f, format = if (is_png) "png" else "jpeg",
                      quality = if (is_png) NULL else quality)
  n_done <- n_done + 1
  message(sprintf("resize-images: %s  %.0f KB -> %.0f KB", f, size_kb, file.size(f) / 1024))
}
if (n_done == 0) message("resize-images: all photos already web-sized.")
