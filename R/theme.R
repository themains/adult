theme_paper <- function() {
  ggplot2::theme_minimal(base_size = 11, base_family = "sans") +
    ggplot2::theme(
      panel.grid.minor = ggplot2::element_blank(),
      strip.text = ggplot2::element_text(face = "bold"),
      legend.position = "top",
      plot.title.position = "plot"
    )
}

# PDF for the paper, PNG for figures shown on GitHub, which cannot display PDFs.
save_figure <- function(plot, name, width = 6.5, height = 4, formats = "pdf") {
  for (format in formats) {
    ggplot2::ggsave(
      project_file("figs", paste0(name, ".", format)), plot,
      width = width, height = height, dpi = 180, bg = "white",
      device = if (format == "pdf") grDevices::cairo_pdf
    )
  }
}

#' Mean and bootstrap 95% interval, as ggplot2::stat_summary() reads them
mean_interval <- function(x, replicates = 10000) {
  # An interval needs some variation; a decile of zeros has none.
  if (length(unique(x)) == 1) {
    return(data.frame(y = x[1], ymin = NA_real_, ymax = NA_real_))
  }
  means <- boot::boot(x, \(values, rows) mean(values[rows]), R = replicates)$t
  data.frame(y = mean(x), ymin = stats::quantile(means, 0.025), ymax = stats::quantile(means, 0.975))
}

bars_with_intervals <- function(fill = "grey70", width = 0.8) {
  list(
    ggplot2::stat_summary(fun = mean, geom = "col", fill = fill, width = width),
    ggplot2::stat_summary(fun.data = mean_interval, geom = "errorbar", width = 0.2, linewidth = 0.4, na.rm = TRUE)
  )
}

plot_deciles <- function(data, outcome, label) {
  data |>
    dplyr::mutate(decile = dplyr::ntile(.data[[outcome]], 10)) |>
    ggplot2::ggplot(ggplot2::aes(decile, .data[[outcome]])) +
    bars_with_intervals() +
    ggplot2::scale_x_continuous(breaks = 1:10) +
    ggplot2::scale_y_continuous(labels = scales::comma) +
    ggplot2::labs(x = "Decile", y = label) +
    theme_paper()
}

#' Most-visited sites, with their category, hours and visits
plot_top_sites <- function(sites, category_source, show_99th_percentile = TRUE, n = 25) {
  top <- dplyr::slice_max(sites, visits, n = n, with_ties = FALSE) |>
    # A site can appear once for each of its categories.
    dplyr::mutate(row = factor(dplyr::row_number(), rev(dplyr::row_number())))
  dots <- ggplot2::ggplot(top, ggplot2::aes(visits, row)) +
    ggplot2::geom_segment(ggplot2::aes(x = 0, xend = visits, yend = row), color = "grey85") +
    ggplot2::geom_point(color = "#08519C", size = 1.8) +
    ggplot2::scale_x_continuous(labels = scales::comma, limits = c(0, NA)) +
    ggplot2::scale_y_discrete(labels = \(x) top$private_domain[as.integer(x)]) +
    ggplot2::labs(x = "Visits", y = NULL) +
    theme_paper() +
    ggplot2::theme(panel.grid.major.y = ggplot2::element_blank())
  if (show_99th_percentile) {
    dots <- dots +
      ggplot2::geom_vline(xintercept = stats::quantile(sites$visits, 0.99), linetype = "dashed", color = "grey40")
  }
  column <- function(text, header, align) {
    ggplot2::ggplot(top, ggplot2::aes(if (align == 0) 0 else 1, row, label = {{ text }})) +
      ggplot2::geom_text(hjust = align, size = 3) +
      ggplot2::scale_x_continuous(limits = c(0, 1), expand = c(0, 0)) +
      ggplot2::labs(title = header) +
      ggplot2::theme_void(base_size = 11) +
      ggplot2::theme(plot.title = ggplot2::element_text(size = 9, face = "bold", hjust = align))
  }
  patchwork::wrap_plots(
    dots,
    column(category, paste0("Category (", category_source, ")"), 0),
    column(scales::comma(hours, 1), "Hours", 1),
    column(scales::comma(visits), "Visits", 1),
    widths = c(4, 3.6, 0.7, 0.9)
  )
}

plot_gaps <- function(gaps, label) {
  ggplot2::ggplot(gaps, ggplot2::aes(quantile, estimate)) +
    ggplot2::geom_ribbon(ggplot2::aes(ymin = conf.low, ymax = conf.high), fill = "grey85") +
    ggplot2::geom_hline(yintercept = 0, color = "grey50", linewidth = 0.4) +
    ggplot2::geom_line(color = "#08519C", linewidth = 0.6) +
    ggplot2::geom_point(color = "#08519C", size = 1.4) +
    ggplot2::scale_x_continuous(breaks = seq(0.1, 0.9, 0.2), labels = \(x) paste0("p", 100 * x)) +
    ggplot2::labs(x = "Quantile", y = label) +
    theme_paper()
}

plot_leisure <- function(curve, x_label, y_label) {
  ggplot2::ggplot(curve, ggplot2::aes(x, estimate)) +
    ggplot2::geom_ribbon(ggplot2::aes(ymin = lower, ymax = upper), fill = "grey85") +
    ggplot2::geom_line(color = "#08519C", linewidth = 0.8) +
    ggplot2::coord_cartesian(ylim = c(0, curve$y_limit[1]), expand = FALSE) +
    ggplot2::labs(x = x_label, y = y_label) +
    theme_paper()
}

hour_axis <- function() {
  ggplot2::scale_x_continuous(
    breaks = seq(0, 21, 3),
    labels = c("12 am", "3 am", "6 am", "9 am", "12 pm", "3 pm", "6 pm", "9 pm")
  )
}
