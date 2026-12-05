# Refresh data/contest-weather.csv: the daily high temperature in Fort Collins on each
# contest winner's date, from historical weather records (Open-Meteo archive, no key needed).
# Runs automatically on every site build; also runnable in RStudio: source("R/update-weather.R")
# If the weather service can't be reached, the existing CSV is left untouched.

library(jsonlite)
out_file <- "data/contest-weather.csv"
lat <- 40.585; lon <- -105.084             # Fort Collins (CSU campus)

w <- read.csv("data/contest-winners.csv", stringsAsFactors = FALSE)
dates <- sort(unique(as.Date(w$date)))
dates <- dates[dates < Sys.Date() - 5]     # the archive lags real time by a few days
if (!length(dates)) quit(save = "no", status = 0)

url <- sprintf(paste0("https://archive-api.open-meteo.com/v1/archive?latitude=%.3f&longitude=%.3f",
                      "&start_date=%s&end_date=%s&daily=temperature_2m_max&timezone=America%%2FDenver"),
               lat, lon, min(dates), max(dates))
res <- tryCatch(fromJSON(url), error = function(e) NULL)
if (is.null(res) || is.null(res$daily)) { message("Weather archive unavailable; keeping ", out_file); quit(save = "no", status = 0) }

d <- data.frame(date = as.Date(res$daily$time), high_c = res$daily$temperature_2m_max)
d <- d[d$date %in% dates, ]
d$high_c <- round(d$high_c, 1)
write.csv(d, out_file, row.names = FALSE)
message("Wrote daily highs for ", nrow(d), " contest dates to ", out_file)
