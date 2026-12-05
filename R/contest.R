# Winners table and Fig. 1 for the First Bumble Bee Contest page.
# Data: data/contest-winners.csv (add one row each spring) and
#       data/inat-spring-bombus.csv (filled automatically by R/update-inat.R).

source("R/site-helpers.R")   # for esc()
species_col <- c(huntii = "#D9A23B", pensylvanicus = "#A6402B", occidentalis = "#2F6F73",
                 bifarius = "#6F7A35", fervidus = "#D2692A", nevadensis = "#8A5A12", other = "#9A927E")
INK <- "#222019"; PAPER <- "#F4EAD5"
read_winners <- function() {
  w <- read.csv("data/contest-winners.csv", stringsAsFactors = FALSE)
  w[is.na(w)] <- ""
  w$date <- as.Date(w$date); w[order(-w$year, w$date), ]
}
FLOWER <- "#8E6FB8"   # flower dots (lavender)
read_inat <- function(f = "data/inat-spring-bombus.csv") {
  if (!file.exists(f)) return(NULL)
  i <- read.csv(f, stringsAsFactors = FALSE)
  if (!nrow(i)) return(NULL)
  i$date <- as.Date(i$date); i
}
fmt_date <- function(d) paste(format(d, "%b"), as.integer(format(d, "%d")))

winners_table_html <- function() {
  w <- read_winners()
  sp <- function(s) paste0("<i>Bombus ", esc(s), "</i>")
  doing <- function(i) {
    b <- w$behavior[i]; f <- w$flower[i]
    # italicize scientific names (capitalized), not common names like "daffodil"
    if (nzchar(f)) paste0(esc(b), " on ", if (grepl("^[A-Z]", f)) paste0("<i>", esc(f), "</i>") else esc(f)) else esc(b)
  }
  when <- function(i) fmt_date(w$date[i])
  wx <- if (file.exists("data/contest-weather.csv")) read.csv("data/contest-weather.csv") else data.frame(date = character(), high_c = numeric())
  high <- function(i) {
    h <- wx$high_c[as.Date(wx$date) == w$date[i]]
    if (length(h) && !is.na(h[1])) sprintf("%.0f °C <small>(%.0f °F)</small>", h[1], h[1] * 9 / 5 + 32) else "—"
  }
  gdd <- function(i) {
    g <- if ("gdd10c" %in% names(wx)) wx$gdd10c[as.Date(wx$date) == w$date[i]] else numeric()
    if (length(g) && !is.na(g[1])) sprintf("%.0f", g[1]) else "—"
  }
  who <- function(i) if (nzchar(w$inat_url[i])) sprintf('<a href="%s">%s</a>', w$inat_url[i], esc(w$found_by[i])) else esc(w$found_by[i])
  rows <- vapply(seq_len(nrow(w)), function(i) sprintf("<tr><td>%d</td><td>%s</td><td>%s</td><td>%s</td><td>%s</td><td>%s</td><td>%s</td><td>%s</td></tr>",
    w$year[i], when(i), high(i), gdd(i), sp(w$species[i]), doing(i), who(i), esc(w$where[i])), "")
  paste0('<div class="frs-table-wrap"><table class="frs-people frs-winners"><caption>TABLE 1. First bumble bees of the year. Day&rsquo;s high is the recorded maximum temperature in Fort Collins that day. GDD<sub>10</sub> is growing degree-days in °C (base 10&nbsp;°C) accumulated in Fort Collins from January 1 to the find date &mdash; a measure of how much spring warmth had built up.</caption>',
         '<thead><tr><th>Year</th><th>Date</th><th>Day&rsquo;s high</th><th>GDD<sub>10</sub></th><th>Species</th><th>Doing</th><th>Found by</th><th>Where</th></tr></thead><tbody>',
         paste(rows, collapse = ""), "</tbody></table></div>")
}

contest_figure_html <- function() {
  w <- read_winners(); inat <- read_inat(); flw <- read_inat("data/inat-spring-flower.csv")
  W <- 820; H <- 430; L <- 92; R <- 232; T <- 30; B <- 62
  years <- seq(min(c(w$year, inat$year)), max(c(w$year, inat$year)))
  # days since Mar 1; axis spans the data, rounded out to half-months
  dsm <- function(d) as.numeric(d - as.Date(paste0(format(d, "%Y"), "-03-01")))
  wd <- dsm(w$date)   # axis: Feb 15 to May 1, widened if a winner falls outside it
  y0 <- min(-14, floor(min(wd) / 15) * 15); y1 <- max(61, ceiling(max(wd) / 15) * 15)
  X <- function(yr) L + (yr - min(years) + 0.5) * (W - L - R) / length(years)
  Y <- function(v) (H - B) - (v - y0) * (H - T - B) / (y1 - y0)
  ref <- as.Date("2001-03-01")
  tick_d <- as.Date(c(outer(c("-01", "-15"), sprintf("2001-%02d", 1:7), function(d, m) paste0(m, d))))
  ticks <- as.numeric(tick_d - ref); ticks <- sort(ticks[ticks >= y0 & ticks <= y1])
  s <- c(sprintf('<svg viewBox="0 0 %d %d" width="100%%" role="img" aria-label="Date of the first bumble bee each year" font-family="Courier Prime, Courier New, monospace" style="max-width:%dpx;display:block">', W, H, W))
  for (v in ticks) {
    s <- c(s, sprintf('<line x1="%d" x2="%d" y1="%.1f" y2="%.1f" stroke="#D9CFB8"/>', L, W - R, Y(v), Y(v)),
           sprintf('<text x="%d" y="%.1f" font-size="13" text-anchor="end" fill="%s">%s</text>', L - 10, Y(v) + 4, INK, fmt_date(ref + v)))
  }
  s <- c(s, sprintf('<line x1="%d" x2="%d" y1="%d" y2="%d" stroke="%s" stroke-width="2"/><line x1="%d" x2="%d" y1="%d" y2="%d" stroke="%s" stroke-width="2"/>',
                    L, L, T, H - B, INK, L, W - R, H - B, H - B, INK))
  for (yr in years) s <- c(s, sprintf('<text x="%.1f" y="%d" font-size="14" text-anchor="middle" fill="%s">%d</text>', X(yr), H - B + 22, INK, yr))
  s <- c(s, sprintf('<text x="22" y="%.1f" font-size="13" text-anchor="middle" fill="%s" transform="rotate(-90 22 %.1f)">Date first bumble bee found</text>', (T + H - B) / 2, INK, (T + H - B) / 2))
  # iNaturalist spring observations: one small gray tick per sighting, stacked to the left of each year
  if (!is.null(inat)) {
    inat$v <- dsm(inat$date)
    inat <- inat[inat$v >= y0 & inat$v <= y1, ]
    for (yr in unique(inat$year)) {
      vv <- sort(inat$v[inat$year == yr])
      for (v in unique(vv)) {
        n <- sum(vv == v)
        for (k in seq_len(min(n, 8))) {
          x1 <- X(yr) - 16 - (k - 1) * 6
          s <- c(s, sprintf('<line x1="%.1f" x2="%.1f" y1="%.1f" y2="%.1f" stroke="#8F8670" stroke-width="2"/>', x1 - 4, x1, Y(v), Y(v)))
        }
      }
    }
  }
  # Pasqueflower sightings: small lavender dots stacked to the right of each year
  if (!is.null(flw)) {
    flw$v <- dsm(flw$date)
    flw <- flw[flw$v >= y0 & flw$v <= y1, ]
    for (yr in unique(flw$year)) {
      vv <- sort(flw$v[flw$year == yr])
      for (v in unique(vv)) {
        n <- sum(vv == v)
        for (k in seq_len(min(n, 8))) {
          cx <- X(yr) + 16 + (k - 1) * 6
          s <- c(s, sprintf('<circle cx="%.1f" cy="%.1f" r="2.4" fill="%s"/>', cx, Y(v), FLOWER))
        }
      }
    }
  }
  for (i in seq_len(nrow(w))) {
    x <- X(w$year[i]); y <- Y(dsm(w$date[i]))
    col <- if (w$species[i] %in% names(species_col)) species_col[[w$species[i]]] else species_col[["other"]]
    tip <- sprintf("<title>%s: B. %s, found by %s%s</title>", fmt_date(w$date[i]), esc(w$species[i]), esc(w$found_by[i]),
                   if (nzchar(w$flower[i])) paste0(" on ", esc(w$flower[i])) else "")
    shape <- if (w$area[i] == "campus") sprintf('<rect x="%.1f" y="%.1f" width="15" height="15" fill="%s" stroke="%s" stroke-width="1.5"/>', x - 7.5, y - 7.5, col, INK)
             else sprintf('<circle cx="%.1f" cy="%.1f" r="8" fill="%s" stroke="%s" stroke-width="1.5"/>', x, y, col, INK)
    s <- c(s, paste0("<g>", tip, shape, "</g>"))
  }
  # key
  kx <- W - R + 24; ky <- T + 10
  used <- unique(w$species)
  s <- c(s, sprintf('<text x="%d" y="%d" font-size="13" font-weight="700" fill="%s">KEY</text>', kx, ky, INK))
  yy <- ky + 2
  for (sp in used) { yy <- yy + 22
    s <- c(s, sprintf('<circle cx="%d" cy="%d" r="7" fill="%s" stroke="%s" stroke-width="1.5"/><text x="%d" y="%d" font-size="13" font-style="italic" fill="%s">B. %s</text>',
                      kx + 7, yy - 4, if (sp %in% names(species_col)) species_col[[sp]] else species_col[["other"]], INK, kx + 22, yy, INK, sp)) }
  yy <- yy + 32
  s <- c(s, sprintf('<circle cx="%d" cy="%d" r="7" fill="#B9B09A" stroke="%s" stroke-width="1.5"/><text x="%d" y="%d" font-size="13" fill="%s">Contest, Larimer Co.</text>', kx + 7, yy - 4, INK, kx + 22, yy, INK))
  yy <- yy + 22
  s <- c(s, sprintf('<rect x="%d" y="%d" width="14" height="14" fill="#B9B09A" stroke="%s" stroke-width="1.5"/><text x="%d" y="%d" font-size="13" fill="%s">Contest, CSU campus</text>', kx, yy - 11, INK, kx + 22, yy, INK))
  if (!is.null(inat)) { yy <- yy + 22
    s <- c(s, sprintf('<line x1="%d" x2="%d" y1="%d" y2="%d" stroke="#8F8670" stroke-width="2"/><line x1="%d" x2="%d" y1="%d" y2="%d" stroke="#8F8670" stroke-width="2"/><text x="%d" y="%d" font-size="13" fill="%s">Bumble bee sightings</text>', kx, kx + 4, yy - 4, yy - 4, kx + 8, kx + 12, yy - 4, yy - 4, kx + 22, yy, INK)) }
  if (!is.null(flw)) { yy <- yy + 22
    s <- c(s, sprintf('<circle cx="%d" cy="%d" r="2.6" fill="%s"/><circle cx="%d" cy="%d" r="2.6" fill="%s"/><text x="%d" y="%d" font-size="13" fill="%s">Easter daisy sightings</text>', kx + 3, yy - 4, FLOWER, kx + 10, yy - 4, FLOWER, kx + 22, yy, INK)) }
  s <- c(s, "</svg>")
  cap <- paste0("FIG. 1. Date of the first bumble bee found each year. Colored points are contest winners (color = species; circles = Larimer County, squares = CSU campus; hover for the finder and date). ",
                if (!is.null(inat)) "Gray ticks (left of each year) are bumble bee sightings posted to iNaturalist from Larimer County that spring, one per observation. " else "",
                if (!is.null(flw)) "Lavender dots (right) are Easter daisy (<i>Townsendia hookeri</i>) sightings — two contest winners were found foraging on it. " else "",
                if (!is.null(inat) || !is.null(flw)) "Sightings update automatically. " else "",
                "Later dates are higher.")
  paste0('<figure class="frs-contest-fig">', paste(s, collapse = "\n"), "<figcaption>", cap, "</figcaption></figure>")
}
