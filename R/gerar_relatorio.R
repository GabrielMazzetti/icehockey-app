library(quarto)

gerar_relatorio <- function(nome, dados, resultado) {
  caminho_saida <- paste0("reports/jogadores/", gsub(" ", "_", nome), ".html")
  
  quarto::quarto_render(
    input = "reports/template.qmd",
    output_file = caminho_saida,
    execute_params = list(
      jogador = nome,
      dados = dados,
      resultado = resultado
    )
  )
  
  return(normalizePath(caminho_saida))
}
