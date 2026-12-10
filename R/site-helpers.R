# Helpers used by index.qmd and publications.qmd to draw the figures and reference lists.
# Base R only (plus yaml, which comes with rmarkdown).

esc <- function(x) {
  x <- gsub("&", "&amp;", x, fixed = TRUE)
  x <- gsub("<", "&lt;", x, fixed = TRUE)
  gsub(">", "&gt;", x, fixed = TRUE)
}

read_pubs <- function() {
  p <- read.csv("data/publications/publications.csv", stringsAsFactors = FALSE, encoding = "UTF-8")
  p[order(-p$year), ]
}

# ---- Reference formatting, old-journal style -------------------------------
# "John M. Mola" -> first author "MOLA, J. M."; later authors "J. M. MOLA".
# Lab members listed in data/publications/lab-authors.csv are shown in bold.
particles <- c("van", "von", "der", "den", "de", "da", "du", "del", "la", "le", "st.")
initials <- function(given) {
  parts <- strsplit(trimws(given), "[ -]+")[[1]]
  parts <- parts[nzchar(parts)]
  paste(vapply(parts, function(p) if (grepl("\\.$", p) && nchar(p) <= 3) p else paste0(substr(p, 1, 1), "."), ""), collapse = " ")
}
split_name <- function(n) {
  parts <- strsplit(trimws(n), " ")[[1]]
  k <- length(parts)
  while (k > 2 && tolower(parts[k - 1]) %in% particles) k <- k - 1
  list(family = paste(parts[k:length(parts)], collapse = " "),
       given = paste(parts[seq_len(k - 1)], collapse = " "))
}
name_key <- function(n) {
  s <- split_name(n)
  paste(tolower(s$family), tolower(substr(s$given, 1, 1)))
}
lab_keys <- function() {
  f <- "data/publications/lab-authors.csv"
  if (!file.exists(f)) return(character())
  l <- read.csv(f, stringsAsFactors = FALSE)
  vapply(l$name, name_key, "")
}
fmt_authors <- function(authors, max_authors = 3, bold = character()) {
  a <- trimws(strsplit(authors, ";")[[1]])
  a <- a[nzchar(a)]
  b <- function(txt, n) if (name_key(n) %in% bold) paste0("<b>", txt, "</b>") else txt
  first <- split_name(a[1])
  lead <- b(esc(paste0(toupper(first$family), ", ", initials(first$given))), a[1])
  if (length(a) == 1) return(paste0(lead, "."))
  if (length(a) > max_authors) {
    if (max_authors <= 3) return(paste0(lead, ", ET AL."))
    shown <- a[2:max_authors]
    rest <- vapply(shown, function(n) { s <- split_name(n); b(esc(paste(initials(s$given), toupper(s$family))), n) }, "")
    return(paste0(lead, ", ", paste(rest, collapse = ", "), ", ET AL."))
  }
  rest <- vapply(a[-1], function(n) { s <- split_name(n); b(esc(paste(initials(s$given), toupper(s$family))), n) }, "")
  if (length(rest) == 1) return(paste0(lead, ", AND ", rest, "."))
  paste0(lead, ", ", paste(rest[-length(rest)], collapse = ", "), ", AND ", rest[length(rest)], ".")
}
ref_html <- function(p, max_authors = 3, bold = character()) {
  title <- sub("([^.?!])$", "\\1.", esc(p$title))
  paste0("<p>", fmt_authors(p$authors, max_authors, bold), " ", p$year, ". ", title, " <i>", esc(p$journal), "</i>. ",
         "<a href=\"", p$doi, "\">", if (grepl("doi.org", p$doi, fixed = TRUE)) "doi" else "link", " ↗</a></p>")
}
# n = how many papers; max_authors = list this many authors before "ET AL." (3 = first author + ET AL.)
refs_html <- function(n = Inf, max_authors = 3, emphasize_lab = TRUE) {
  p <- read_pubs()
  p <- head(p, min(n, nrow(p)))
  bold <- if (emphasize_lab) lab_keys() else character()
  paste0("<div class=\"frs-refs\">\n", paste(vapply(seq_len(nrow(p)), function(i) ref_html(p[i, ], max_authors, bold), ""), collapse = "\n"), "\n</div>")
}

# ---- Topic tags --------------------------------------------------------------
# Hand-set tags in data/publications/paper-topics.csv win; any newer paper is tagged by the
# keyword patterns in data/publications/topics.csv (matched against title + OpenAlex keywords).
topic_table <- function() read.csv("data/publications/topics.csv", stringsAsFactors = FALSE)
paper_tags <- function(pubs, topics) {
  manual <- read.csv("data/publications/paper-topics.csv", stringsAsFactors = FALSE)
  lapply(seq_len(nrow(pubs)), function(i) {
    m <- manual$tags[tolower(manual$doi) == tolower(pubs$doi[i])]
    if (length(m) && nzchar(m[1])) return(strsplit(m[1], ";")[[1]])
    txt <- tolower(paste(pubs$title[i], pubs$keywords[i]))
    topics$tag[vapply(topics$pattern, function(pt) grepl(pt, txt, perl = TRUE), TRUE)]
  })
}
paper_group <- function(tags) {
  if (any(tags %in% c("fire", "forest"))) return("fire")
  if (any(tags %in% c("climate", "vert")) && !("bumble" %in% tags)) return("global")
  if ("bumble" %in% tags) return("bumble")
  if (all(tags %in% c("poll", "phen"))) return("fire")
  "urban"
}

group_style <- list(
  bumble = list(col = "#D9A23B", stroke = "#7A5208", fill = TRUE,  radius = "50%", rot = "none",          label = "Bumble bee biology",       labcol = "#7A5208"),
  urban  = list(col = "#2F6F73", stroke = "#2F6F73", fill = FALSE, radius = "50%", rot = "none",          label = "Wild bees &amp; cities",   labcol = "#2F6F73"),
  fire   = list(col = "#A6402B", stroke = "#A6402B", fill = TRUE,  radius = "0",   rot = "none",          label = "Fire, forests &amp; flowers", labcol = "#A6402B"),
  global = list(col = "#6F7A35", stroke = "#6F7A35", fill = FALSE, radius = "0",   rot = "rotate(45deg)", label = "Global change",            labcol = "#6F7A35")
)

# ---- Fig. 2: topics through time --------------------------------------------
timeline_html <- function(n_rows = 12) {
  pubs <- read_pubs(); topics <- topic_table()
  tags <- paper_tags(pubs, topics)
  counts <- vapply(topics$tag, function(t) sum(vapply(tags, function(x) t %in% x, TRUE)), 0)
  top <- topics[order(-counts), ][seq_len(min(n_rows, nrow(topics))), ]
  top <- top[counts[top$tag] > 0, ]
  yrs <- seq(min(pubs$year), max(pubs$year))
  rows <- vapply(seq_len(nrow(top)), function(r) {
    t <- top$tag[r]; col <- group_style[[top$group[r]]]$col
    cells <- vapply(yrs, function(y) {
      n <- sum(vapply(seq_along(tags), function(i) pubs$year[i] == y && t %in% tags[[i]], TRUE))
      sz <- if (n == 0) 0 else if (n == 1) 11 else 18
      sprintf("<span class=\"cell\"><span class=\"dot\" style=\"width:%dpx;height:%dpx;background:%s\"></span></span>", sz, sz, col)
    }, "")
    paste0("<div class=\"tl-row\"><span class=\"lab\">", esc(top$label[r]), "</span>", paste(cells, collapse = ""), "</div>")
  }, "")
  axis <- paste0("<div class=\"tl-row axis\"><span></span>", paste0("<span>'", substr(yrs, 3, 4), "</span>", collapse = ""), "</div>")
  paste0("<figure><div class=\"frs-timeline\" style=\"--ncol:", length(yrs), "\"><div class=\"tl-grid\">",
         paste(rows, collapse = ""), axis, "</div></div>",
         "<figcaption>FIG. 2. Topics through time. Each dot is a publication on that topic in that year (larger = two).</figcaption></figure>")
}

# ---- Fig. 3: PCoA of papers by topic (Jaccard) --------------------------------
ordination_html <- function() {
  pubs <- read_pubs(); topics <- topic_table()
  tags <- paper_tags(pubs, topics)
  ok <- lengths(tags) > 0
  pubs <- pubs[ok, ]; tags <- tags[ok]
  X <- t(vapply(tags, function(x) as.integer(topics$tag %in% x), integer(nrow(topics))))
  d <- dist(X, method = "binary")            # Jaccard dissimilarity for presence/absence
  ord <- cmdscale(d, k = 2, eig = TRUE)
  pos <- ord$eig[ord$eig > 0]
  pct <- round(100 * ord$eig[1:2] / sum(pos))
  set.seed(3)
  xy <- ord$points + matrix(rnorm(length(ord$points), 0, 0.02), ncol = 2)
  sc <- function(v) (v - min(v)) / (max(v) - min(v))
  x <- 6 + sc(xy[, 1]) * 88; y <- 8 + sc(xy[, 2]) * 80
  grp <- vapply(tags, paper_group, "")
  pts <- vapply(seq_along(x), function(i) {
    s <- group_style[[grp[i]]]
    cls <- paste0("pt", if (x[i] > 70) " tip-left" else if (x[i] < 30) " tip-right" else "", if (y[i] < 22) " tip-below" else "")
    sprintf("<a class=\"%s\" href=\"%s\" data-tip=\"%s (%d)\" aria-label=\"%s (%d)\" style=\"left:%.1f%%;top:%.1f%%\"><i style=\"background:%s;border-color:%s;border-radius:%s;transform:%s\"></i></a>",
            cls, pubs$doi[i], esc(pubs$title[i]), pubs$year[i], esc(pubs$title[i]), pubs$year[i], x[i], y[i],
            if (s$fill) s$col else "transparent", s$stroke, s$radius, s$rot)
  }, "")
  labs <- vapply(names(group_style), function(g) {
    if (!any(grp == g)) return("")
    cx <- min(max(mean(x[grp == g]) - 10, 1), 70); cy <- min(max(mean(y[grp == g]) - 9, 1), 92)
    sprintf("<span class=\"grp\" style=\"left:%.0f%%;top:%.0f%%;color:%s\">%s</span>", cx, cy, group_style[[g]]$labcol, group_style[[g]]$label)
  }, "")
  paste0("<figure><div class=\"frs-ord\"><div class=\"ylab\">PCoA 2 (", pct[2], "%)</div><div class=\"plotcol\"><div class=\"plot\">",
         paste(pts, collapse = ""), paste(labs, collapse = ""), "</div><div class=\"xlab\">PCoA 1 (", pct[1], "%)</div></div></div>",
         "<figcaption>FIG. 3. Ordination of publications (n = ", nrow(pubs), "; PCoA, Jaccard) by topic. ",
         "● bumble bee biology ○ wild bees &amp; cities ■ fire, forests &amp; flowers ◇ global change. Hover over or tap a point to see the paper; click to open it.</figcaption></figure>")
}

# ---- Research page: one section per theme -----------------------------------
# Words come from data/pages/research-themes.yml; papers are sorted into themes automatically
# with the same grouping used for the Fig. 2 & 3 colors/shapes.
theme_marker <- function(g) {
  s <- group_style[[g]]
  sprintf("<i class=\"frs-theme-mark\" style=\"background:%s;border-color:%s;border-radius:%s;transform:%s\"></i>",
          if (s$fill) s$col else "transparent", s$stroke, s$radius, s$rot)
}
research_themes_md <- function(n_papers = 5, max_authors = 3) {
  themes <- yaml::read_yaml("data/pages/research-themes.yml")
  pubs <- read_pubs(); tags <- paper_tags(pubs, topic_table())
  grp <- vapply(tags, function(t) if (length(t)) paper_group(t) else NA_character_, "")
  bold <- lab_keys()
  out <- vapply(themes, function(th) {
    g <- th$key; p <- pubs[!is.na(grp) & grp == g, , drop = FALSE]
    s <- group_style[[g]]
    img <- if (length(th$image) && nzchar(th$image))
      sprintf("\n\n![%s](%s){.frs-theme-img}", if (length(th$caption)) th$caption else "", th$image) else ""
    stat <- if (nrow(p)) sprintf("%d papers, %d&ndash;%d", nrow(p), min(p$year), max(p$year)) else "no papers yet"
    refs <- if (nrow(p)) paste0("<div class=\"frs-refs\">\n",
      paste(vapply(seq_len(min(n_papers, nrow(p))), function(i) ref_html(p[i, ], max_authors, bold), ""), collapse = "\n"), "\n</div>") else ""
    paste0("::: {.frs-theme #theme-", g, "}\n",
           "## ", theme_marker(g), esc(th$heading), " {.unnumbered}\n\n",
           "<p class=\"frs-theme-stat\" style=\"color:", s$labcol, "\">", stat, "</p>\n\n",
           th$text, img, "\n\n",
           if (nrow(p)) paste0("<p class=\"frs-theme-sub\">Recent publications</p>\n\n", refs, "\n\n") else "",
           ":::\n")
  }, "")
  paste(out, collapse = "\n")
}
