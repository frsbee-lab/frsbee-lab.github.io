# Refresh data/publications/publications.csv from OpenAlex.
# Runs automatically on every site build (see .github/workflows/publish.yml).
# If OpenAlex can't be reached, the existing CSV is left untouched.

library(jsonlite)

author_id <- "A5087242838"   # John M. Mola on OpenAlex (ORCID 0000-0002-5394-9071)
mailto    <- "john.mola@colostate.edu"
out_file  <- "data/publications/publications.csv"

# Records to leave off the publication list (datasets, theses, appendices).
skip_types   <- c("dataset", "dissertation", "other", "paratext", "peer-review", "erratum")
skip_sources <- c("Digital Collections of Colorado", "Figshare", "DRYAD", "Zenodo")

# Papers without a DOI are normally skipped (most no-DOI records are theses, datasets, etc.).
# To include one, add its OpenAlex ID (the W... number from its openalex.org address) to
# data/publications/no-doi-papers.csv, with the journal name to show. It links to its web page instead.
no_doi <- if (file.exists("data/publications/no-doi-papers.csv"))
  read.csv("data/publications/no-doi-papers.csv", stringsAsFactors = FALSE) else data.frame(openalex_id = character(), journal = character())

url <- paste0(
  "https://api.openalex.org/works?filter=author.id:", author_id,
  "&per-page=200&sort=publication_date:desc",
  "&select=id,title,publication_year,doi,type,primary_location,authorships,keywords",
  "&mailto=", mailto
)

res <- tryCatch(fromJSON(url, simplifyVector = FALSE), error = function(e) NULL)
if (is.null(res) || length(res$results) == 0) {
  message("OpenAlex unavailable; keeping existing ", out_file)
  quit(save = "no", status = 0)
}

`%||%` <- function(a, b) if (is.null(a) || length(a) == 0) b else a

rows <- lapply(res$results, function(w) {
  src <- w$primary_location$source$display_name %||% NA_character_
  oa_id <- sub(".*/", "", w$id %||% "")
  link <- w$doi %||% NA_character_
  listed <- oa_id %in% no_doi$openalex_id
  if (is.na(link) && listed) {
    link <- w$primary_location$landing_page_url %||% paste0("https://openalex.org/", oa_id)
    j <- no_doi$journal[no_doi$openalex_id == oa_id][1]
    if (!is.na(j) && nzchar(j)) src <- j
  }
  data.frame(
    year     = w$publication_year %||% NA_integer_,
    title    = gsub("<[^>]+>", "", w$title %||% ""),
    journal  = src,
    doi      = link,   # DOI address, or the paper's web page for listed no-DOI papers
    type     = w$type %||% NA_character_,
    listed   = listed,
    authors  = paste(vapply(w$authorships, function(a) a$author$display_name %||% "", ""), collapse = "; "),
    keywords = paste(vapply(w$keywords, function(k) k$display_name %||% "", ""), collapse = "; "),
    stringsAsFactors = FALSE
  )
})
pubs <- do.call(rbind, rows)

keep <- (pubs$listed | (!(pubs$type %in% skip_types) &
  !is.na(pubs$journal) &
  !vapply(pubs$journal, function(j) any(startsWith(j, skip_sources)), TRUE))) &
  !is.na(pubs$doi) & nzchar(pubs$title)
pubs <- pubs[keep, ]
pubs <- pubs[!duplicated(tolower(pubs$title)), ]
pubs <- pubs[order(-pubs$year), c("year", "title", "journal", "doi", "authors", "keywords")]

write.csv(pubs, out_file, row.names = FALSE, fileEncoding = "UTF-8")
message("Wrote ", nrow(pubs), " publications to ", out_file)
