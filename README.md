# Drone Racing FPV 0.5
Open project.godot in Godot 4.4.1 and press F5. Android: upload all files including .github/workflows/android.yml to GitHub, run Android APK in Actions and download the artifact. Debug signing may change between CI runs. Test touch, sensor calibration, all flight modes, tunnel clearance and three laps. Cars are decorative. No external assets. No engine or APK test performed locally.

## 0.6
CONFIG abre menu de voo e pausa a física. Ajuste tamanho, opacidade e lados dos controles. Minimap mostra circuito e posição; horizonte usa atitude do drone. Configurações valem durante a sessão. Para Android, publique todos os arquivos inclusive .github e execute Actions > Android APK. APK debug ainda não compilado neste ambiente.

## 0.7: competição
A corrida começa após três segundos. CONFIG permite mudar dificuldade (reinicia a corrida). Os adversários seguem os portais sem colisões. Ao concluir três voltas, veja os resultados e o pódio; pilotos ainda em corrida continuam até terminar. Recorde salvo em user://records.cfg. Teste largada, reinício, três dificuldades, classificação, persistência e chegada. Não há APK compilado nesta entrega.

## 0.9 — Garagem
Abra GARAGEM durante a corrida para pausar a simulação. Navegue pelos cinco modelos, compre e equipe, altere a cor e melhore três componentes até nível 3. O perfil é salvo em user://garage.cfg. Recompensas são concedidas uma vez por corrida concluída. Os modelos são variantes geométricas do mesmo chassi; a prévia gira automaticamente. Teste compra, saldo insuficiente, reinício do aplicativo, bônus e conclusão de corrida. A exportação continua pelo workflow Android existente; APK não compilado localmente.

## Versão 0.9
Abra CONFIG e selecione Cidade, Montanhas ou Industrial; Corrida ou Exploração; Limpo, Chuva, Neblina ou Vento; Ciclo, Dia ou Noite. Feche CONFIG para salvar os ajustes. Trocar mapa ou modo reinicia a sessão. Exploração não concede recompensas. Os três cenários compartilham o percurso de seis portais; recordes separados por mapa. Áudio ambiental sintetizado. Teste cada combinação no Godot e no Android. Não houve execução local do motor.
