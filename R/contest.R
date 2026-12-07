# Winners table and Fig. 1 for the First Bumble Bee Contest page.
# Data: data/contest/contest-winners.csv (add one row each spring) and
#       data/contest/inat-spring-bombus.csv (filled automatically by R/update-inat.R).

source("R/site-helpers.R")   # for esc()
species_col <- c(huntii = "#D9A23B", pensylvanicus = "#A6402B", occidentalis = "#2F6F73",
                 bifarius = "#6F7A35", fervidus = "#D2692A", nevadensis = "#8A5A12", other = "#9A927E")
INK <- "#222019"; PAPER <- "#F4EAD5"
# Dates may be typed as 2026-03-13, 3/13/2026 or 3/13/26 (Excel likes to change them)
parse_contest_date <- function(x) {
  x <- trimws(as.character(x))
  d <- as.Date(x, "%Y-%m-%d")
  i <- is.na(d) & grepl("^\\d{1,2}/\\d{1,2}/\\d{4}$", x); d[i] <- as.Date(x[i], "%m/%d/%Y")
  i <- is.na(d) & grepl("^\\d{1,2}/\\d{1,2}/\\d{2}$", x);  d[i] <- as.Date(x[i], "%m/%d/%y")
  d
}
read_winners <- function() {
  w <- read.csv("data/contest/contest-winners.csv", stringsAsFactors = FALSE, check.names = FALSE)
  w[is.na(w)] <- ""
  # Optional notes column: any column whose name contains "note" (e.g. "John's notes")
  nc <- grep("note", names(w), ignore.case = TRUE, value = TRUE)
  w$notes <- if (length(nc)) as.character(w[[nc[1]]]) else ""
  w$date <- parse_contest_date(w$date); w[order(-w$year, w$date), ]
}
FLOWER <- "#8E6FB8"   # flower dots (lavender)
read_inat <- function(f = "data/contest/inat-spring-bombus.csv") {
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
  wx <- if (file.exists("data/contest/contest-weather.csv")) read.csv("data/contest/contest-weather.csv") else data.frame(date = character(), high_c = numeric())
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
  paste0('<div class="frs-table-wrap"><table class="frs-people frs-winners"><caption>TABLE 2. Full records. Day&rsquo;s high is the recorded maximum temperature in Fort Collins that day. GDD<sub>10</sub> is growing degree-days in °C (base 10&nbsp;°C) accumulated in Fort Collins from January 1 to the find date &mdash; a measure of how much spring warmth had built up.</caption>',
         '<thead><tr><th>Year</th><th>Date</th><th>Day&rsquo;s high</th><th>GDD<sub>10</sub></th><th>Species</th><th>Doing</th><th>Found by</th><th>Where</th></tr></thead><tbody>',
         paste(rows, collapse = ""), "</tbody></table></div>")
}

attr_esc <- function(x) gsub('"', "&quot;", esc(x), fixed = TRUE)
read_wx <- function() if (file.exists("data/contest/contest-weather.csv")) read.csv("data/contest/contest-weather.csv") else data.frame(date = character(), high_c = numeric())

# Details shown when a contest winner is clicked/tapped
winner_info <- function(w, i, wx) {
  d <- w$date[i]
  h <- wx$high_c[as.Date(wx$date) == d]
  g <- if ("gdd10c" %in% names(wx)) wx$gdd10c[as.Date(wx$date) == d] else numeric()
  fl <- w$flower[i]
  doing <- if (nzchar(fl)) paste0(esc(w$behavior[i]), " on ", if (grepl("^[A-Z]", fl)) paste0("<i>", esc(fl), "</i>") else esc(fl)) else esc(w$behavior[i])
  who <- if (nzchar(w$inat_url[i])) sprintf('<a href="%s">%s</a> (iNaturalist ↗)', w$inat_url[i], esc(w$found_by[i])) else esc(w$found_by[i])
  paste0("<b>", w$year[i], " winner &middot; ", fmt_date(d), if (nzchar(w$time[i])) paste0(", ", esc(w$time[i])) else "", "</b><br>",
         "<i>Bombus ", esc(w$species[i]), "</i>", if (nzchar(doing)) paste0(" &mdash; ", doing) else "", "<br>",
         "Found by: ", who, "<br>",
         if (nzchar(w$where[i])) paste0("Where: ", esc(w$where[i]), "<br>") else "",
         if (length(h) && !is.na(h[1])) sprintf("Day&rsquo;s high: %.0f °C (%.0f °F)", h[1], h[1] * 9 / 5 + 32) else "",
         if (length(g) && !is.na(g[1])) sprintf(" &middot; GDD<sub>10</sub>: %.0f", g[1]) else "",
         if (nzchar(trimws(w$notes[i]))) paste0("<span class=\"cf-note\"><b>John&rsquo;s notes:</b> ", esc(trimws(w$notes[i])), "</span>") else "")
}

# Slim "Hall of Fame" list shown under the figure (details live in the figure and the full records)
hall_of_fame_html <- function() {
  w <- read_winners()
  who <- function(i) if (nzchar(w$inat_url[i])) sprintf('<a href="%s">%s</a>', w$inat_url[i], esc(w$found_by[i])) else esc(w$found_by[i])
  rows <- vapply(seq_len(nrow(w)), function(i) sprintf("<tr><td>%d</td><td>%s</td><td>%s%s<span class=\"hof-sp\"><i>Bombus %s</i></span></td><td><i>Bombus %s</i></td></tr>",
    w$year[i], fmt_date(w$date[i]), who(i), if (w$area[i] == "campus") " <small>(campus)</small>" else "", esc(w$species[i]), esc(w$species[i])), "")
  paste0('<div class="frs-table-wrap"><table class="frs-people frs-winners frs-hof"><caption>TABLE 1. Hall of Fame: first bumble bees of the year.</caption>',
         '<thead><tr><th>Year</th><th>Date</th><th>Found by</th><th>Species</th></tr></thead><tbody>', paste(rows, collapse = ""), "</tbody></table></div>")
}

# Full table, collapsed until clicked
full_records_html <- function() paste0('<details class="frs-records"><summary>Full records (weather, behavior, location) </summary>', winners_table_html(), '</details>')

contest_figure_html <- function() {
  w <- read_winners(); inat <- read_inat(); flw <- read_inat("data/contest/inat-spring-flower.csv"); wx <- read_wx()
  place_id <- if (file.exists("data/contest/inat-place-id.txt")) readLines("data/contest/inat-place-id.txt", n = 1) else ""
  inat_link <- function(taxon, d) sprintf("https://www.inaturalist.org/observations?taxon_id=%s%s&d1=%s&d2=%s&quality_grade=research&captive=false",
                                          taxon, if (nzchar(place_id)) paste0("&place_id=", place_id) else "", d, d)
  # Plot only (the key is HTML below it, so text stays readable on phones)
  W <- 640; H <- 430; L <- 112; R <- 16; T <- 22; B <- 52; FS <- 16
  years <- seq(min(c(w$year, inat$year)), max(c(w$year, inat$year)))
  dsm <- function(d) as.numeric(d - as.Date(paste0(format(d, "%Y"), "-03-01")))   # days since Mar 1
  wd <- dsm(w$date)   # axis: Feb 15 to May 1, widened if a winner falls outside it
  y0 <- min(-14, floor(min(wd) / 15) * 15); y1 <- max(61, ceiling(max(wd) / 15) * 15)
  X <- function(yr) L + (yr - min(years) + 0.5) * (W - L - R) / length(years)
  Y <- function(v) (H - B) - (v - y0) * (H - T - B) / (y1 - y0)
  ref <- as.Date("2001-03-01")
  tick_d <- as.Date(c(outer(c("-01", "-15"), sprintf("2001-%02d", 1:7), function(d, m) paste0(m, d))))
  ticks <- as.numeric(tick_d - ref); ticks <- sort(ticks[ticks >= y0 & ticks <= y1])
  s <- sprintf('<svg viewBox="0 0 %d %d" width="100%%" role="img" aria-label="Date of the first bumble bee each year" font-family="Courier Prime, Courier New, monospace">', W, H)
  for (v in ticks) {
    s <- c(s, sprintf('<line x1="%d" x2="%d" y1="%.1f" y2="%.1f" stroke="#D9CFB8"/>', L, W - R, Y(v), Y(v)),
           sprintf('<text x="%d" y="%.1f" font-size="%d" text-anchor="end" fill="%s">%s</text>', L - 10, Y(v) + 5, FS, INK, fmt_date(ref + v)))
  }
  s <- c(s, sprintf('<line x1="%d" x2="%d" y1="%d" y2="%d" stroke="%s" stroke-width="2"/><line x1="%d" x2="%d" y1="%d" y2="%d" stroke="%s" stroke-width="2"/>',
                    L, L, T, H - B, INK, L, W - R, H - B, H - B, INK))
  for (yr in years) s <- c(s, sprintf('<text x="%.1f" y="%d" font-size="%d" text-anchor="middle" fill="%s">%d</text>', X(yr), H - B + 26, FS, INK, yr))
  s <- c(s, sprintf('<text class="cf-ytitle" x="20" y="%.1f" font-size="%d" text-anchor="middle" fill="%s" transform="rotate(-90 20 %.1f)">Date first bumble bee found</text>', (T + H - B) / 2, FS - 1, INK, (T + H - B) / 2))
  # Sightings: one mark per observation, stacked left (bees) or right (Easter daisy) of each year.
  # Each date gets an invisible tap target that shows the count and links to those observations.
  marks <- function(df, side, taxon, label, draw) {
    if (is.null(df)) return(character())
    df$v <- dsm(df$date); df <- df[df$v >= y0 & df$v <= y1, ]
    out <- character()
    for (yr in unique(df$year)) {
      dd <- df[df$year == yr, ]
      for (v in sort(unique(dd$v))) {
        n <- sum(dd$v == v); d <- dd$date[dd$v == v][1]
        xs <- X(yr) + side * (16 + (seq_len(min(n, 8)) - 1) * 6)
        info <- sprintf('<b>%s &middot; %s</b><br>%d %s on iNaturalist (Larimer County)<br><a href="%s">See %s ↗</a>',
                        fmt_date(d), yr, n, if (n == 1) label[1] else label[2], inat_link(taxon, d), if (n == 1) "it" else "them")
        x0 <- min(xs) - 6; x1 <- max(xs) + 6
        out <- c(out, sprintf('<g class="cf-pt" tabindex="0" data-info="%s">%s<rect x="%.1f" y="%.1f" width="%.1f" height="10" fill="transparent"/></g>',
                              attr_esc(info), paste(vapply(xs, function(x) draw(x, Y(v)), ""), collapse = ""), x0, Y(v) - 5, x1 - x0))
      }
    }
    out
  }
  s <- c(s, marks(inat, -1, 52775, c("bumble bee sighting", "bumble bee sightings"),
                  function(x, y) sprintf('<line x1="%.1f" x2="%.1f" y1="%.1f" y2="%.1f" stroke="#8F8670" stroke-width="2"/>', x - 4, x, y, y)))
  s <- c(s, marks(flw, 1, "Townsendia%20hookeri", c("Easter daisy sighting", "Easter daisy sightings"),
                  function(x, y) sprintf('<circle cx="%.1f" cy="%.1f" r="2.6" fill="%s"/>', x, y, FLOWER)))
  # Contest winners
  for (i in seq_len(nrow(w))) {
    x <- X(w$year[i]); y <- Y(dsm(w$date[i]))
    col <- if (w$species[i] %in% names(species_col)) species_col[[w$species[i]]] else species_col[["other"]]
    shape <- if (w$area[i] == "campus") sprintf('<rect x="%.1f" y="%.1f" width="16" height="16" fill="%s" stroke="%s" stroke-width="1.5"/>', x - 8, y - 8, col, INK)
             else sprintf('<circle cx="%.1f" cy="%.1f" r="8.5" fill="%s" stroke="%s" stroke-width="1.5"/>', x, y, col, INK)
    s <- c(s, sprintf('<g class="cf-pt cf-win" tabindex="0" data-info="%s"><circle cx="%.1f" cy="%.1f" r="16" fill="transparent"/>%s</g>',
                      attr_esc(winner_info(w, i, wx)), x, y, shape))
  }
  s <- c(s, "</svg>")
  # HTML key
  sw <- function(inner) sprintf('<svg width="18" height="18" viewBox="0 0 18 18" aria-hidden="true">%s</svg>', inner)
  key <- c(vapply(unique(w$species), function(sp) sprintf('<span>%s <i>B. %s</i></span>',
             sw(sprintf('<circle cx="9" cy="9" r="7" fill="%s" stroke="%s" stroke-width="1.5"/>', if (sp %in% names(species_col)) species_col[[sp]] else species_col[["other"]], INK)), esc(sp)), ""),
           sprintf('<span>%s Contest, Larimer Co.</span>', sw(sprintf('<circle cx="9" cy="9" r="7" fill="#B9B09A" stroke="%s" stroke-width="1.5"/>', INK))),
           sprintf('<span>%s Contest, CSU campus</span>', sw(sprintf('<rect x="2" y="2" width="14" height="14" fill="#B9B09A" stroke="%s" stroke-width="1.5"/>', INK))),
           if (!is.null(inat)) sprintf('<span>%s Bumble bee sightings</span>', sw('<line x1="2" x2="6" y1="9" y2="9" stroke="#8F8670" stroke-width="2"/><line x1="9" x2="13" y1="9" y2="9" stroke="#8F8670" stroke-width="2"/>')),
           if (!is.null(flw)) sprintf('<span>%s Easter daisy sightings</span>', sw(sprintf('<circle cx="5" cy="9" r="2.6" fill="%s"/><circle cx="12" cy="9" r="2.6" fill="%s"/>', FLOWER, FLOWER))))
  cap <- paste0("FIG. 1. Date of the first bumble bee found each year (later dates are higher). Colored points are contest winners. ",
                if (!is.null(inat)) "Gray ticks (left of each year) are bumble bee sightings posted to iNaturalist from Larimer County that spring. " else "",
                if (!is.null(flw)) "Lavender dots (right) are Easter daisy (<i>Townsendia hookeri</i>) sightings &mdash; two contest winners were found foraging on it. " else "",
                if (!is.null(inat) || !is.null(flw)) "Sightings update automatically. " else "",
                "Tap or click any point for details.")
  js <- '<script>(function(){document.querySelectorAll(".frs-contest-fig").forEach(function(f){var box=f.querySelector(".frs-cf-info"),def=box.innerHTML,cur=null;
function show(g){if(cur)cur.classList.remove("on");if(cur===g){cur=null;box.innerHTML=def;box.classList.remove("on");return;}cur=g;g.classList.add("on");box.innerHTML=g.getAttribute("data-info");box.classList.add("on");}
f.querySelectorAll(".cf-pt").forEach(function(g){g.addEventListener("click",function(){show(g)});g.addEventListener("keydown",function(e){if(e.key==="Enter"||e.key===" "){e.preventDefault();show(g)}});});});})();</script>'
  paste0('<figure class="frs-contest-fig"><div class="frs-cf-scroll">', paste(s, collapse = "\n"), '</div>',
         '<div class="frs-cf-key">', paste(key[nzchar(key)], collapse = ""), '</div>',
         '<div class="frs-cf-info" aria-live="polite"><span class="frs-cf-hint">Tap or click a point for details.</span></div>',
         "<figcaption>", cap, "</figcaption></figure>", js)
}
