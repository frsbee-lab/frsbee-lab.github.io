# Refresh data/contest-weather.csv for each contest winner's date, using historical weather
# for Fort Collins (Open-Meteo archive; no key needed):
#   high_c  - that day's maximum temperature (°C)
#   gdd55f  - growing degree-days, base 55 °F, accumulated from Jan 1 to that date:
#             sum over days of max(0, (Tmax + Tmin)/2 - 55), temperatures in °F
# Runs automatically on every site build; also runnable in RStudio: source("R/update-weather.R")
# If the weather service can't be reached, the existing CSV is left untouched.

library(jsonlite)
out_file <- "data/contest-weather.csv"
lat <- 40.585; lon <- -105.084             # Fort Collins (CSU campus)
base_f <- 55

w <- read.csv("data/contest-winners.csv", stringsAsFactors = FALSE)
dates <- sort(unique(as.Date(w$date)))
dates <- dates[dates < Sys.Date() - 5]     # the archive lags real time by a few days
if (!length(dates)) quit(save = "no", status = 0)

out <- list()
for (yr in unique(format(dates, "%Y"))) {
  last <- max(dates[format(dates, "%Y") == yr])
  url <- sprintf(paste0("https://archive-api.open-meteo.com/v1/archive?latitude=%.3f&longitude=%.3f",
                        "&start_date=%s-01-01&end_date=%s&daily=temperature_2m_max,temperature_2m_min",
                        "&temperature_unit=fahrenheit&timezone=America%%2FDenver"), lat, lon, yr, last)
  res <- tryCatch(fromJSON(url), error = function(e) NULL)
  if (is.null(res) || is.null(res$daily)) { message("Weather archive unavailable; keeping ", out_file); quit(save = "no", status = 0) }
  d <- data.frame(date = as.Date(res$daily$time), tmax = res$daily$temperature_2m_max, tmin = res$daily$temperature_2m_min)
  d$gdd <- cumsum(pmax(0, (d$tmax + d$tmin) / 2 - base_f, na.rm = TRUE))
  hit <- d[d$date %in% dates, ]
  out[[yr]] <- data.frame(date = hit$date, high_c = round((hit$tmax - 32) * 5 / 9, 1), gdd55f = round(hit$gdd, 1))
  Sys.sleep(1)
}
res <- do.call(rbind, out)
write.csv(res, out_file, row.names = FALSE)
message("Wrote daily highs and GDD (base 55 F) for ", nrow(res), " contest dates to ", out_file)
