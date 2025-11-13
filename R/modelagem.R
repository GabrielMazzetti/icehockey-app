simular_gols_binomial <- function(dados) {
  n <- mean(dados$games, na.rm = TRUE)
  p <- mean(dados$goals / dados$games, na.rm = TRUE)
  
  sim <- rbinom(100, size = round(n), prob = p)
  
  list(
    sim = sim,
    media = mean(sim),
    min = min(sim),
    max = max(sim),
    p = p
  )
}
