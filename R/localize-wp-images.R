# ONE-TIME: copy images from the old WordPress site into the news post folders.
#
# The posts imported from molalab.org still load their photos from the old site.
# Run this ONCE in RStudio (from the project folder) before WordPress is shut down:
#
#   source("R/localize-wp-images.R")
#
# For every news post it downloads each molalab.org image into that post's folder,
# tries to grab the full-size original instead of WordPress's small thumbnails,
# and rewrites the post to use the local copy. Then commit and push.
# Images hosted elsewhere (e.g. old Google Docs links) are left alone and reported.

posts <- list.files("news/posts", pattern = "^index\\.qmd$", recursive = TRUE, full.names = TRUE)
pattern <- "https?://(www\\.)?molalab\\.org/wp-content/uploads/[^)\"'\\s]+"

for (f in posts) {
  txt <- readLines(f, warn = FALSE, encoding = "UTF-8")
  urls <- unique(unlist(regmatches(txt, gregexpr(pattern, txt, perl = TRUE))))
  if (!length(urls)) next
  dir <- dirname(f)
  for (u in urls) {
    full <- sub("-(\\d+)x(\\d+)(\\.[A-Za-z]+)$", "\\3", u)   # strip -300x232 size suffix
    name <- tolower(basename(full))
    name <- gsub("[^a-z0-9._-]+", "-", name)
    dest <- file.path(dir, name)
    ok <- file.exists(dest)
    for (try_url in unique(c(full, u))) {
      if (ok) break
      ok <- tryCatch({ utils::download.file(try_url, dest, mode = "wb", quiet = TRUE); TRUE },
                     error = function(e) FALSE, warning = function(w) FALSE)
    }
    if (ok) {
      txt <- gsub(u, name, txt, fixed = TRUE)
      message("  saved ", dest)
    } else {
      message("  could not download ", u)
    }
  }
  writeLines(txt, f, useBytes = TRUE)
}
others <- unique(unlist(lapply(posts, function(f) {
  t <- readLines(f, warn = FALSE)
  m <- unlist(regmatches(t, gregexpr("!\\[[^]]*\\]\\((https?://[^)]+)\\)", t)))
  m[!grepl("molalab\\.org", m)]
})))
if (length(others)) message("\nImages still hosted elsewhere (check they load; replace if broken):\n", paste(others, collapse = "\n"))
message("\nDone. Images also get resized automatically on the next render. Commit and push.")
