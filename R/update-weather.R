# Refresh data/contest/contest-weather.csv for each contest winner's date, using historical weather
# for Fort Collins (Open-Meteo archive; no key needed):
#   high_c  - that day's maximum temperature (°C)
#   gdd10c  - growing degree-days, base 10 °C, accumulated from Jan 1 to that date:
#             sum over days of max(0, (Tmax + Tmin)/2 - 10), temperatures in °C
# Runs automatically on every site build; also runnable in RStudio: source("R/update-weather.R")
# If the weather service can't be reached, the existing CSV is left untouched.

library(jsonlite)
out_file <- "data/contest/contest-weather.csv"
lat <- 40.585; lon <- -105.084             # Fort Collins (CSU campus)
base_c <- 10

# Dates may be typed as 2026-03-13, 3/13/2026 or 3/13/26 (Excel likes to change them)
parse_contest_date <- function(x) {
  x <- trimws(as.character(x))
  d <- as.Date(x, "%Y-%m-%d")
  i <- is.na(d) & grepl("^\\d{1,2}/\\d{1,2}/\\d{4}$", x); d[i] <- as.Date(x[i], "%m/%d/%Y")
  i <- is.na(d) & grepl("^\\d{1,2}/\\d{1,2}/\\d{2}$", x);  d[i] <- as.Date(x[i], "%m/%d/%y")
  d
}
w <- read.csv("data/contest/contest-winners.csv", stringsAsFactors = FALSE)
dates <- sort(unique(parse_contest_date(w$date)))
dates <- dates[dates < Sys.Date() - 5]     # the archive lags real time by a few days
if (!length(dates)) quit(save = "no", status = 0)

out <- list()
for (yr in unique(format(dates, "%Y"))) {
  last <- max(dates[format(dates, "%Y") == yr])
  url <- sprintf(paste0("https://archive-api.open-meteo.com/v1/archive?latitude=%.3f&longitude=%.3f",
                        "&start_date=%s-01-01&end_date=%s&daily=temperature_2m_max,temperature_2m_min",
                        "&timezone=America%%2FDenver"), lat, lon, yr, last)
  res <- tryCatch(fromJSON(url), error = function(e) NULL)
  if (is.null(res) || is.null(res$daily)) { message("Weather archive unavailable; keeping ", out_file); quit(save = "no", status = 0) }
  d <- data.frame(date = as.Date(res$daily$time), tmax = res$daily$temperature_2m_max, tmin = res$daily$temperature_2m_min)
  d$gdd <- cumsum(pmax(0, (d$tmax + d$tmin) / 2 - base_c, na.rm = TRUE))
  hit <- d[d$date %in% dates, ]
  out[[yr]] <- data.frame(date = hit$date, high_c = round(hit$tmax, 1), gdd10c = round(hit$gdd, 1))
  Sys.sleep(1)
}
res <- do.call(rbind, out)
write.csv(res, out_file, row.names = FALSE)
message("Wrote daily highs and GDD (base 10 C) for ", nrow(res), " contest dates to ", out_file)
