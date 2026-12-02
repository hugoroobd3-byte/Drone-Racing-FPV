# Web Edition 0.9
1. Extraia o ZIP. Envie todos os arquivos, inclusive .github/workflows/web.yml, para a raiz do repositório, branch main.
2. Settings > Pages > Build and deployment > Source > GitHub Actions.
3. Actions > Godot Web - GitHub Pages > Run workflow. Aguarde build e deploy verdes.
4. Abra https://hugoroobd3-byte.github.io/Drone-Racing-FPV/ no Chrome. URL prevista, não publicada por este pacote.
5. Use paisagem, toque na tela para liberar áudio, toque SENSOR e mantenha imóvel para calibrar. Se não houver leitura, use joysticks. Eixos e permissões precisam de teste físico.
Exportação sem threads para hospedagem estática sem cabeçalhos de isolamento. WebGL 2 obrigatório. Áudio, partículas, neblina e armazenamento local dependem do navegador. Não apague dados do site se quiser manter progresso.
Para teste local com Godot 4.4.1 e templates: exporte preset Web para build/web/index.html; execute python -m http.server 8000 --directory build/web e abra http://localhost:8000. Sensores em outro aparelho exigem HTTPS.
APK e workflow Android preservados. Nenhuma compilação executada neste ambiente.
