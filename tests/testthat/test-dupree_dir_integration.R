context("Integration tests for `dupree_dir()`")

test_that("`dupree_dir` fails early when passed a nonexisting dir", {
  expect_error(
    dupree_dir(file.path("testdata", "not-a-dir")),
    regexp = "does not exist",
    info = "dir passed to `dupree_dir` should exist"
  )
})

test_that("All .R files in subdirs are assessed by dupree_dir()", {
  # the test-package "anRpackage" contains
  # - ./R/anRpackage-internal.R
  # - and ./inst/dir1/R/dont_dup_me.R
  # - both of these files should be included by `dupree_dir()`
  package <- file.path("testdata", "anRpackage")
  r_content <- c(
    file.path("R", "anRpackage-internal.R"),
    file.path("inst", "dir1", "R", "dont_dup_me.R")
  )
  expect_is(
    dupree_dir(package),
    "dups",
    info = "dupree_dir should return with class `dups`"
  )
  expect_silent(
    dupree_dir(package)
  )

  dups <- as.data.frame(dupree_dir(package))
  observed_files <- unique(c(dups$file_a, dups$file_b))
  expected_files <- file.path(package, r_content)
  expect_equal(
    sort(observed_files),
    sort(expected_files)
  )
})

test_that("`dupree_dir` accepts multiple existing paths", {
  package <- file.path("testdata", "anRpackage")
  paths <- c(
    file.path(package, "R"),
    file.path(package, "inst")
  )
  expected_files <- c(
    file.path(package, "R", "anRpackage-internal.R"),
    file.path(package, "inst", "dir1", "R", "dont_dup_me.R")
  )

  expect_silent(res <- dupree_dir(paths))
  expect_is(res, "dups")

  dups <- as.data.frame(res)
  observed_files <- unique(c(dups$file_a, dups$file_b))
  expect_equal(sort(observed_files), sort(expected_files))
})

test_that("`dupree_dir` deduplicates overlapping paths", {
  package <- file.path("testdata", "anRpackage")
  r_dir <- file.path(package, "R")
  base_dups <- as.data.frame(dupree_dir(r_dir))
  expected_norm_files <- sort(unique(
    normalizePath(c(base_dups$file_a, base_dups$file_b), winslash = "/")
  ))

  for (variant in list(
    c(r_dir, r_dir),
    c(r_dir, file.path(".", r_dir)),
    c(r_dir, normalizePath(r_dir, winslash = "/"))
  )) {
    dups <- as.data.frame(dupree_dir(variant))
    observed_norm_files <- sort(unique(
      normalizePath(c(dups$file_a, dups$file_b), winslash = "/")
    ))
    expect_equal(nrow(dups), nrow(base_dups))
    expect_equal(dups$score, base_dups$score)
    expect_true(all(dups$score < 1))
    expect_equal(observed_norm_files, expected_norm_files)
  }

  expect_equal(
    as.data.frame(dupree_dir(c(package, r_dir))),
    as.data.frame(dupree_dir(package))
  )
})

test_that("`dupree_dir` fails early when any path in a vector does not exist", {
  existing_dir <- file.path("testdata", "anRpackage", "R")
  missing_dir <- file.path("testdata", "not-a-dir")
  missing_dir_2 <- file.path("testdata", "also-not-a-dir")

  expect_error(
    dupree_dir(c(existing_dir, missing_dir)),
    regexp = "not-a-dir.*does not exist"
  )
  expect_error(
    dupree_dir(c(missing_dir, missing_dir_2)),
    regexp = "not-a-dir, .*also-not-a-dir.*do not exist"
  )
  expect_error(
    dupree_dir(character(0)),
    regexp = "non-empty character vector"
  )
})
