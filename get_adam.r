library(pharmaverseadam)
library(haven)

datasets <- data(package = "pharmaverseadam")$results[, "Item"]

for (ds in datasets) {
  write_xpt(
    getExportedValue("pharmaverseadam", ds),
    paste0(ds, ".xpt")
  )
}
