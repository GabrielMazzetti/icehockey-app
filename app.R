# app.R
library(shiny)
library(shinythemes)
library(jsonlite)
library(DT)
library(ggplot2)
library(rmarkdown)
library(dplyr)
library(tidyr)

ui <- fluidPage(
  theme = shinytheme("cyborg"),
  titlePanel("🏒 Ice Hockey Player Stats Explorer"),
  
  sidebarLayout(
    sidebarPanel(
      textInput("player_name", "Digite o nome do jogador:", "Connor McDavid"),
      actionButton("search_btn", "Buscar Jogador", icon = icon("search")),
      br(), br(),
      tags$p("Este app busca estatísticas reais de jogadores da NHL via Python e gera relatórios automáticos."),
      tags$hr(),
      tags$p("Desenvolvido com R + Python 🐍")
    ),
    
    mainPanel(
      uiOutput("player_info"),
      tabsetPanel(
        tabPanel("📊 Estatísticas", DTOutput("tabela")),
        tabPanel("📈 Gráficos", plotOutput("grafico_combinado")),
        tabPanel("📄 Relatório", uiOutput("relatorio"))
      )
    )
  )
)

server <- function(input, output, session) {
  observeEvent(input$search_btn, {
    jogador <- input$player_name
    
    # executa o scraping Python
    system(paste("python python/scraping.py", shQuote(jogador)), intern = TRUE)
    
    dados_path <- "python/dados_jogador.json"
    if (!file.exists(dados_path)) {
      showNotification("Erro: arquivo JSON não encontrado. Verifique o scraping.", type = "error")
      return(NULL)
    }
    
    dados <- fromJSON(dados_path)
    dados <- dados[!is.na(dados$season) & dados$season != "", ]
    
    # informações do jogador
    output$player_info <- renderUI({
      tagList(
        h3(paste("Jogador:", jogador)),
        if (!all(is.na(dados$teamAbbrev))) {
          p(paste("Times:", paste(unique(na.omit(dados$teamAbbrev)), collapse = ", ")))
        } else {
          p("Time: não identificado")
        },
        tags$hr()
      )
    })
    
    # tabela de estatísticas
    output$tabela <- renderDT({
      datatable(dados, options = list(pageLength = 10, scrollX = TRUE))
    })
    
    # gráfico combinado: gols, assistências e pontos
    output$grafico_combinado <- renderPlot({
      dados_long <- dados %>%
        select(season, goals, assists, points) %>%
        pivot_longer(cols = c(goals, assists, points), names_to = "metrica", values_to = "valor")
      
      ggplot(dados_long, aes(x = season, y = valor, fill = metrica)) +
        geom_bar(stat = "identity", position = "dodge") +
        scale_fill_manual(values = c("goals" = "#1f78b4", "assists" = "#33a02c", "points" = "#ff9933")) +
        labs(title = paste("Gols, Assistências e Pontos —", jogador),
             x = "Temporada", y = "Quantidade") +
        theme_minimal(base_size = 14) +
        theme(
          plot.background = element_rect(fill = "#121212"),
          panel.background = element_rect(fill = "#121212"),
          axis.text.x = element_text(angle = 45, hjust = 1, color = "white"),
          axis.text.y = element_text(color = "white"),
          axis.title = element_text(color = "white"),
          plot.title = element_text(color = "white", face = "bold", size = 16),
          legend.title = element_blank(),
          legend.text = element_text(color = "white"),
          legend.background = element_rect(fill = "#121212")
        )
    })
    
    # geração automática do relatório
    qmd_file <- "relatorio.Rmd"
    pdf_file <- "relatorio.pdf"
    
    if (file.exists(qmd_file)) {
      # renderiza o relatório em PDF (executado apenas ao clicar no botão)
      rmarkdown::render(qmd_file, output_file = pdf_file, quiet = TRUE)
    }
    
    output$relatorio <- renderUI({
      if (!file.exists(pdf_file)) {
        return(tags$p("Relatório ainda não foi criado ou gerado."))
      }
      
      tags$a("📄 Abrir relatório gerado (PDF)", href = pdf_file, target = "_blank")
    })
  })
}

shinyApp(ui, server)