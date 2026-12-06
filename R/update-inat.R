# Refresh data/contest/inat-spring-bombus.csv: every research-grade, wild bumble bee (Bombus)
# observation on iNaturalist in Larimer County, Colorado, from Jan 1 to Apr 30 of each
# contest year (just the dates). Drawn as gray ticks in Fig. 1 on the contest page.
# Runs automatically on every site build (see .github/workflows/publish.yml).
# You can also run it in RStudio: source("R/update-inat.R")
# If iNaturalist can't be reached, the existing CSV is left untouched.

library(jsonlite)
out_file   <- "data/contest/inat-spring-bombus.csv"
first_year <- 2023                      # first year of the contest
bombus_id  <- 52775                     # iNaturalist taxon id for genus Bombus
api <- "https://api.inaturalist.org/v1"

`%||%` <- function(a, b) if (is.null(a) || length(a) == 0) b else a
get <- function(url) tryCatch(fromJSON(url, simplifyVector = FALSE), error = function(e) NULL)

# Find Larimer County's iNaturalist place id by name (cached in the CSV's folder after first run)
place_file <- "data/contest/inat-place-id.txt"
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
fetch_spring <- function(taxon_id) {
  rows <- list()
  for (y in first_year:this_year) {
    page <- 1
    repeat {
      url <- sprintf(paste0("%s/observations?taxon_id=%d&place_id=%d&d1=%d-01-01&d2=%d-04-30",
                            "&quality_grade=research&captive=false&order_by=observed_on&order=asc&per_page=200&page=%d"),
                     api, taxon_id, place_id, y, y, page)
      res <- get(url)
      Sys.sleep(1)                       # be polite to the API
      if (is.null(res)) return(NULL)
      d <- vapply(res$results, function(o) o$observed_on %||% NA_character_, "")
      d <- d[!is.na(d)]
      if (length(d)) rows[[length(rows) + 1]] <- data.frame(year = y, date = d)
      if (length(res$results) < 200 || page >= 10) break
      page <- page + 1
    }
  }
  if (length(rows)) do.call(rbind, rows) else data.frame(year = integer(), date = character())
}

# Bumble bees
bees <- fetch_spring(bombus_id)
if (is.null(bees)) { message("iNaturalist unavailable; keeping ", out_file); quit(save = "no", status = 0) }
write.csv(bees, out_file, row.names = FALSE)
message("Wrote ", nrow(bees), " spring iNaturalist Bombus observations to ", out_file)

# An early-spring flower for comparison. Change `flower_name` to try a different plant.
flower_name <- "Townsendia hookeri"         # Easter daisy; two contest winners were foraging on it
flower_file <- "data/contest/inat-spring-flower.csv"
tx <- get(paste0(api, "/taxa?q=", utils::URLencode(flower_name), "&per_page=5"))
flower_id <- NA
if (!is.null(tx) && length(tx$results)) {
  hit <- Filter(function(t) identical(tolower(t$name), tolower(flower_name)), tx$results)
  flower_id <- if (length(hit)) hit[[1]]$id else tx$results[[1]]$id
}
if (!is.na(flower_id)) {
  fl <- fetch_spring(flower_id)
  if (!is.null(fl)) {
    write.csv(fl, flower_file, row.names = FALSE)
    message("Wrote ", nrow(fl), " spring iNaturalist ", flower_name, " observations to ", flower_file)
  }
}
