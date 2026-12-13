# UTILIZAÇÃO DE IA — The Last Shift

**UC:** Programação para Mobilidade | **Instituição:** ISCTE | **Ano letivo:** 2026/2027

## Ferramenta e finalidade

Foi utilizado o ChatGPT (OpenAI), incluindo geração de texto, código e imagens, ao longo do desenvolvimento do projeto. A assistência foi extensa e incluiu propostas de implementação, blocos completos de código, correções, scripts e explicações. Não se tratou apenas de revisão ortográfica ou sugestões pontuais. O objetivo foi apoiar a concretização de um jogo móvel 2D com autenticação, backend, administração, jogabilidade e interface.

## Registo das áreas de utilização

| Área | Finalidade do apoio de IA | Partes do projeto |
|---|---|---|
| Planeamento | Ideação do jogo, organização das tarefas, definição das funcionalidades e estrutura em camadas. | Arquitetura geral, pastas `lib/`, `assets/`, `test/`. |
| Autenticação | Propostas e revisão de código de registo, login, logout, recuperação de palavra-passe e perfil; diagnóstico de deep links. | `auth_service.dart`, `auth_provider.dart`, ecrãs de autenticação, `main.dart`, manifesto Android. |
| Administração e segurança | Código e SQL para gestão de perfis, bloqueio, indicadores, gestão de pontuações, configuração remota e RLS/RPC; análise de permissões. | `admin_service.dart`, `admin_game_service.dart`, ecrãs `admin_*`, funções e políticas Supabase. |
| Interface e navegação | Estrutura de ecrãs, rotas declarativas, proteção por sessão/papel, landscape, ajustes de layout e identidade visual. | `app_router.dart`, `screens/`, `widgets/`, recursos Android. |
| Motor de jogo | Propostas e implementação assistida de sprites, movimento, colisões, IA, salas, iluminação, temporizador, energia e dificuldade. | `lib/game/` e `game_screen.dart`. |
| Tarefas e progressão | Geração e revisão de minijogos, pontuação, bónus, desbloqueio de noites, gravação e ranking. | `night_task_screen.dart`, `night_selection_screen.dart`, `game_result_service.dart`, `night_service.dart`, `game_service.dart`, RPCs. |
| Notificações e partilha | Código e SQL de notificações internas, avisos, leitura, desbloqueio de noites e partilha nativa. | `notification_service.dart`, `game_notification.dart`, ecrãs de notificações, `game_screen.dart`. |
| Áudio | Implementação de serviços, síntese de parte dos efeitos, gestão de volume e ciclo de vida, preferências persistentes. | `menu_audio_service.dart`, `game_audio_service.dart`, `settings_screen.dart`, `assets/audio/`. |
| Recursos visuais | Geração de sprites, cenários, adaptação estética inspirada em FNAF e criação de ícone vetorial. | `assets/images/`, `android/app/src/main/res/`. |
| Testes e resolução de problemas | Propostas de testes unitários e de widget, interpretação de mensagens de erro, comandos Flutter, Git, ADB e PowerShell. | `test/`, alterações de código e processo de desenvolvimento. |
| Documentação | Redação assistida do README, registo de IA, créditos, matriz de requisitos e consultas de exportação SQL. | `README.md`, este documento, `about_screen.dart`, `supabase/`. |

## Integração e validação humana

A estudante selecionou funcionalidades, integrou o código sugerido no Android Studio e no Supabase, executou comandos e testes, avaliou a jogabilidade num dispositivo Android, reportou erros e solicitou alterações. Os resultados de `flutter analyze`, `flutter test` e os testes manuais permitiram corrigir problemas ao longo do desenvolvimento. A aprovação dos testes não garante a ausência de erros. O código e as decisões devem ser compreendidos e explicados pela estudante na defesa.

## Limitações e transparência

- A utilização de IA foi substancial e está declarada; não se atribui exclusivamente à estudante a redação de todas as implementações.
- A origem dos recursos de terceiros está indicada no README e no ecrã Sobre. Geração assistida por IA e atribuição de créditos não eliminam os direitos sobre personagens e sons de terceiros.
- O sistema de notificações é interno, via Supabase Realtime, e não implementa notificações push do sistema com a app encerrada.
- A exportação documental do backend não foi validada por um restauro integral.
- As referências técnicas e eventuais fontes de código de terceiros devem ser confirmadas antes da entrega; não se inventam fontes nem licenças.

**Ferramenta:** [ChatGPT — OpenAI](https://chatgpt.com/). Registo elaborado com apoio da própria ferramenta, para revisão e confirmação pela autora antes da entrega.
