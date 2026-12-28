library(pgirmess)
library(spdep)

assert_no_warnings <- function(expr) {
  warnings_seen <- character(0)
  val <- withCallingHandlers(
    expr,
    warning = function(w) {
      warnings_seen <<- c(warnings_seen, conditionMessage(w))
      invokeRestart("muffleWarning")
    }
  )
  stopifnot(length(warnings_seen) == 0L)
  val
}

# 1. Documentation example (COL.OLD) produces no subgraph warnings
data(oldcol)
coords_old <- cbind(COL.OLD$X, COL.OLD$Y)
res_old_m <- assert_no_warnings(correlog(coords_old, COL.OLD$CRIME))
res_old_g <- assert_no_warnings(correlog(coords_old, COL.OLD$CRIME, method = "Geary"))
stopifnot(
  inherits(res_old_m, "correlog"),
  inherits(res_old_g, "correlog"),
  nrow(res_old_m) == 12L,
  nrow(res_old_g) == 12L,
  all(is.finite(res_old_m[, "coef"])),
  all(is.finite(res_old_g[, "coef"])),
  identical(attr(res_old_m, "Method"), "Moran I statistic"),
  identical(attr(res_old_g, "Method"), "Geary C statistic")
)

# 2. Clustered dataset with empty intermediate distance classes (issue #4)
lat1 <- c(
  16.6333, 14.1167, 10.7667, 11.0000, 9.8667, 8.4833, 6.9000,
  6.6333, 7.5000, 1.4167, 3.8667, 1.8667, 19.5000, 21.5000
)
lon1 <- c(
  -119.7167, -122.9833, -120.0833, -123.3833, -122.4000, -123.3500, -121.9333,
  -124.5833, -133.5000, -173.0000, 159.3333, 157.3333, 155.5000, 158.0000
)
xy1 <- cbind(lon1, lat1)
zv1 <- c(0.85, 0.705, 0.686, 0.65, 0.627, 0.62, 0.598, 0.578, 0.558, 0.543, 0.533, 0.467, 0.45, 0.422)

res1_m <- assert_no_warnings(correlog(xy1, zv1))
res1_g <- assert_no_warnings(correlog(xy1, zv1, method = "Geary"))
stopifnot(
  nrow(res1_m) == 8L,
  nrow(res1_g) == 8L,
  all(res1_m[3:6, "n"] == 0),
  all(is.na(res1_m[3:6, "coef"])),
  all(is.na(res1_m[3:6, "p.value"])),
  all(is.finite(res1_m[c(1, 2, 7, 8), "coef"])),
  all(is.finite(res1_g[c(1, 2, 7, 8), "coef"])),
  identical(attr(res1_m, "Method"), "Moran I statistic"),
  identical(attr(res1_g, "Method"), "Geary C statistic")
)

pdf(NULL)
on.exit(dev.off(), add = TRUE)
plot(res1_m)
plot(res1_g)

# 3. Dataset with small (<= 3 observations) or empty classes across nbclass values (issue #4)
lon2 <- c(
  -43.165, -43.163, -43.086, -43.046, -43.615, -44.176,
  -43.129, -41.703, -44.307, -42.025, -43.193, -41.919
)
lat2 <- c(
  -22.955, -22.947, -22.954, -22.971, -23.049, -23.145,
  -22.905, -22.415, -22.966, -22.882, -22.988, -22.5328
)
xy2 <- cbind(lon2, lat2)
zv2 <- c(2.83, 5.87, 3.67, 4.02, 4.02, 3.31, 5.65, 3.83, 3.17, 3.55, 2.95, 3.94)

res2_def <- assert_no_warnings(correlog(xy2, zv2))
stopifnot(nrow(res2_def) == 8L, any(is.finite(res2_def[, "coef"])))
plot(res2_def)

for (nb in 2:12) {
  rm <- assert_no_warnings(correlog(xy2, zv2, nbclass = nb))
  rg <- assert_no_warnings(correlog(xy2, zv2, method = "Geary", nbclass = nb))
  stopifnot(
    nrow(rm) == nb,
    nrow(rg) == nb,
    any(is.finite(rm[, "coef"])),
    any(is.finite(rg[, "coef"]))
  )
}

# 4. Error handling for invalid method and all-failing classes
err_method <- tryCatch(
  correlog(xy2, zv2, method = "Pearson"),
  error = function(e) conditionMessage(e)
)
stopifnot(identical(err_method, "Method must be 'Moran' or 'Geary'"))

err_const <- tryCatch(
  correlog(xy2, rep(1, length(zv2))),
  error = function(e) conditionMessage(e)
)
stopifnot(identical(err_const, "Bad selection of class breaks, try another one..."))
