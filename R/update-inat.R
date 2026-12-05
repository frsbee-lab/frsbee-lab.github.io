# Refresh data/inat-first-bombus.csv: the earliest research-grade, wild bumble bee
# (Bombus) observation on iNaturalist in Larimer County, Colorado, for each contest year.
# Runs automatically on every site build (see .github/workflows/publish.yml).
# You can also run it in RStudio: source("R/update-inat.R")
# If iNaturalist can't be reached, the existing CSV is left untouched.

library(jsonlite)
out_file   <- "data/inat-first-bombus.csv"
first_year <- 2023                      # first year of the contest
bombus_id  <- 52775                     # iNaturalist taxon id for genus Bombus
api <- "https://api.inaturalist.org/v1"

`%||%` <- function(a, b) if (is.null(a) || length(a) == 0) b else a
get <- function(url) tryCatch(fromJSON(url, simplifyVector = FALSE), error = function(e) NULL)

# Find Larimer County's iNaturalist place id by name (cached in the CSV's folder after first run)
place_file <- "data/inat-place-id.txt"
place_id <- if (file.exists(place_file)) as.integer(readLines(place_file, n = 1)) else NA
if (is.na(place_id)) {
  res <- get(paste0(api, "/places/autocomplete?q=Larimer%20County"))
  if (is.null(res)) { message("iNaturalist unavailable; keeping ", out_file); quit(save = "no", status = 0) }
  hit <- Filter(function(p) grepl("Larimer", p$display_name %||% "") && grepl("CO|Colorado", p$display_name %||% ""), res$results)
  if (!length(hit)) { message("Couldn't find Larimer County on iNaturalist"); quit(save = "no", status = 0) }
  place_id <- hit[[1]]$id
  writeLines(as.character(place_id), place_file)
}

this_year <- as.integer(format(Sys.Date(), "%Y"))
rows <- list()
for (y in first_year:this_year) {
  url <- sprintf(paste0("%s/observations?taxon_id=%d&place_id=%d&d1=%d-01-01&d2=%d-12-31",
                        "&quality_grade=research&captive=false&order_by=observed_on&order=asc&per_page=1"),
                 api, bombus_id, place_id, y, y)
  res <- get(url)
  Sys.sleep(1)                           # be polite to the API
  if (is.null(res)) { message("iNaturalist unavailable; keeping ", out_file); quit(save = "no", status = 0) }
  if (!length(res$results)) next
  o <- res$results[[1]]
  rows[[length(rows) + 1]] <- data.frame(
    year = y, date = o$observed_on %||% NA,
    taxon = o$taxon$name %||% "Bombus",
    observer = o$user$name %||% o$user$login %||% "",
    url = o$uri %||% "", stringsAsFactors = FALSE)
}
if (length(rows)) {
  write.csv(do.call(rbind, rows), out_file, row.names = FALSE, fileEncoding = "UTF-8")
  message("Wrote ", length(rows), " years of first iNaturalist Bombus records to ", out_file)
}
