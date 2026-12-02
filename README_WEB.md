# Drone Racing FPV 0.9 — Web

1. Extraia o ZIP. Publique todo o conteúdo na raiz do repositório hugoroobd3-byte/Drone-Racing-FPV, incluindo a pasta oculta .github. Use Git local se o upload pelo navegador omitir essa pasta.
2. Em Settings > Pages > Build and deployment > Source, selecione GitHub Actions.
3. Em Actions > Web - GitHub Pages > Run workflow, escolha main.
4. Após build e deploy verdes, abra https://hugoroobd3-byte.github.io/Drone-Racing-FPV/ no Chrome.

Exportação local: instale Godot 4.4.1 e os templates correspondentes, importe project.godot, exporte o preset Web para build/web/index.html. Sirva com `python -m http.server 8000 --directory build/web` e abra http://localhost:8000 no computador. Não abra o HTML por file://.

Web usa Compatibility/WebGL 2 e exportação sem threads para evitar dependência de isolamento cross-origin. Android permanece configurado. Sensores dependem do navegador, HTTPS e permissões; toque SENSOR e mantenha o aparelho imóvel. Se não houver leitura, use os joysticks. Salvamento Web depende do armazenamento do navegador; limpar dados pode apagar progresso.

Testes pendentes: compilação real, publicação, toque, sensores, áudio, salvamento e FPS. Não foi executado Godot neste ambiente.
