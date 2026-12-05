# ONE-TIME (re-runnable): copy images from the old WordPress site into this project.
#
# Pages imported from molalab.org (news posts, people, outreach, contest, research)
# still load their photos from the old site. Run this in RStudio while molalab.org is
# still online:
#
#   source("R/localize-wp-images.R")
#
# It downloads each molalab.org image, tries to grab the full-size original instead of
# WordPress's small thumbnails, saves it next to the page that uses it, and rewrites the
# page to use the local copy. Then commit and push. Safe to run again; finished images are skipped.
#
#   news/posts/<post>/index.qmd -> saved in that post's folder
#   people/*.qmd                -> images/people/
#   other pages                 -> images/pages/

files <- c(list.files("news/posts", pattern = "^index\\.qmd$", recursive = TRUE, full.names = TRUE),
           list.files("people", pattern = "\\.qmd$", full.names = TRUE),
           list.files(".", pattern = "\\.qmd$", full.names = TRUE))
pattern <- "https?://(www\\.)?molalab\\.org/wp-content/uploads/[^)\"'\\s]+"

for (f in unique(files)) {
  txt <- readLines(f, warn = FALSE, encoding = "UTF-8")
  urls <- unique(unlist(regmatches(txt, gregexpr(pattern, txt, perl = TRUE))))
  urls <- urls[!grepl("\\.pdf$", urls, ignore.case = TRUE)]   # leave linked PDFs (slides) alone
  if (!length(urls)) next
  if (startsWith(f, "news/posts")) {
    dest_dir <- dirname(f); ref_prefix <- ""
  } else if (startsWith(f, "people/")) {
    dest_dir <- "images/people"; ref_prefix <- "../images/people/"
  } else {
    dest_dir <- "images/pages"; ref_prefix <- "images/pages/"
  }
  dir.create(dest_dir, showWarnings = FALSE, recursive = TRUE)
  stem <- tools::file_path_sans_ext(basename(f))
  for (u in urls) {
    full <- sub("-(\\d+)x(\\d+)(\\.[A-Za-z]+)$", "\\3", u)   # strip -300x232 size suffix
    name <- tolower(utils::URLdecode(basename(full)))
    name <- gsub("[^a-z0-9._-]+", "-", name)
    if (startsWith(f, "people/") && stem != "index") name <- paste0(stem, ".", tools::file_ext(name))
    dest <- file.path(dest_dir, name)
    ok <- file.exists(dest)
    for (try_url in unique(c(full, u))) {
      if (ok) break
      ok <- tryCatch({ utils::download.file(try_url, dest, mode = "wb", quiet = TRUE); TRUE },
                     error = function(e) FALSE, warning = function(w) FALSE)
    }
    if (ok) {
      txt <- gsub(u, paste0(ref_prefix, name), txt, fixed = TRUE)
      message("  saved ", dest)
    } else {
      message("  could not download ", u)
    }
  }
  writeLines(txt, f, useBytes = TRUE)
}
message("\nDone. Photos are resized automatically on the next render. Commit and push.")
