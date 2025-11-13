import requests
import pandas as pd
import sys
import os

def buscar_id_jogador(nome_jogador):
    """
    Busca o ID do jogador pelo nome, varrendo os elencos oficiais de todos os times da NHL.
    Essa abordagem é estável e não depende das rotas antigas /stats/rest/en.
    """
    print(f"🔍 Buscando ID para '{nome_jogador}'...")

    teams_url = "https://api-web.nhle.com/v1/standings/now"
    r = requests.get(teams_url)
    r.raise_for_status()
    data = r.json()

    # obtém todos os times atuais
    teams = [team["teamAbbrev"]["default"] for team in data["standings"]]
    nome_jogador_lower = nome_jogador.lower()

    for team in teams:
        roster_url = f"https://api-web.nhle.com/v1/roster/{team}/current"
        r = requests.get(roster_url)
        r.raise_for_status()
        roster = r.json()

        for player in roster["forwards"] + roster["defensemen"] + roster["goalies"]:
            if nome_jogador_lower in player["firstName"]["default"].lower() + " " + player["lastName"]["default"].lower():
                player_id = player["id"]
                player_name = player["firstName"]["default"] + " " + player["lastName"]["default"]
                print(f"🏒 Jogador encontrado: {player_name} (ID {player_id}) — Time {team}")
                return player_id, player_name, team

    print("❌ Nenhum jogador encontrado com esse nome.")
    return None


def buscar_dados_jogador(player_id):
    """
    Busca estatísticas de temporada para o jogador com o ID obtido.
    """
    print(f"📈 Buscando estatísticas para player_id={player_id}...")
    url = f"https://api-web.nhle.com/v1/player/{player_id}/landing"
    r = requests.get(url)
    r.raise_for_status()
    data = r.json()

    if "seasonTotals" not in data or not data["seasonTotals"]:
        print("Nenhum dado estatístico encontrado.")
        return None

    # extrair cada linha com segurança
    registros = []
    for season in data["seasonTotals"]:
        registro = {
            "season": season.get("season", ""),
            "teamAbbrev": None,
            "goals": season.get("goals", 0),
            "assists": season.get("assists", 0),
            "points": season.get("points", 0),
            "gamesPlayed": season.get("gamesPlayed", 0)
        }

        # tenta capturar o time, independente da estrutura
        if "teamAbbrev" in season:
            registro["teamAbbrev"] = season["teamAbbrev"]
        elif "team" in season and isinstance(season["team"], dict):
            registro["teamAbbrev"] = season["team"].get("abbrev")

        registros.append(registro)

    df = pd.DataFrame(registros)
    df["season"] = df["season"].astype(str)
    df = df.sort_values("season")

    output_dir = os.path.dirname(os.path.abspath(__file__))
    df.to_json(os.path.join(output_dir, "dados_jogador.json"), orient="records", indent=4)
    df.to_csv(os.path.join(output_dir, "dados_jogador.csv"), index=False)

    print("✅ Dados salvos com sucesso.")
    return df



if __name__ == "__main__":
    if len(sys.argv) != 2:
        print("Uso: python scraping.py '<nome do jogador>'")
        sys.exit(1)

    nome_jogador = sys.argv[1]
    resultado = buscar_id_jogador(nome_jogador)

    if resultado:
        player_id, nome_correto, team = resultado
        df = buscar_dados_jogador(player_id)
        if df is not None:
            print(df)
    else:
        print("⚠️ Não foi possível encontrar o jogador.")
