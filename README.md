# The Last Shift

**Programação para Mobilidade · ISCTE · Desenvolvimento de Software e Aplicações · 2026/2027**  
Vertente B — Jogo com Flame | Android | Versão 1.0.0

The Last Shift é um jogo académico 2D de terror e sobrevivência, inspirado em Five Nights at Freddy's. O jogador assume o papel de um guarda-noturno numa pizzeria e tem como objetivo sobreviver das 00:00 às 06:00, evitando quatro animatronics, gerindo a energia e utilizando as câmaras de segurança. As oito tarefas opcionais e os bónus de rapidez permitem obter pontuações. Existem quatro guardas selecionáveis e três noites com dificuldade progressiva.

## Funcionalidades

- **Jogador:** registo, autenticação, recuperação da palavra-passe, seleção de noite e personagem, partida, pausa, reinício, perfil, progresso, ranking, partilha de resultados, notificações internas e definições de áudio persistentes.
- **Administrador:** gestão de utilizadores, alteração de perfil, bloqueio/desbloqueio, quatro indicadores, remoção de pontuações, configuração remota da velocidade dos animatronics e do consumo de energia, envio de avisos e modo de teste sem registo de resultados.
- **Jogo:** três salas interligadas, sprites animados, colisões, controlos táteis, iluminação, câmaras, tarefas, áudio ambiental, risadas por proximidade e jumpscares. A sobrevivência não depende da conclusão de todas as tarefas.

## Instalação

### APK Android

Instalar o APK de release entregue no Moodle num dispositivo Android. Autorizar a instalação a partir da origem utilizada, caso o Android o solicite. É necessária uma ligação à Internet para autenticação e acesso às funcionalidades remotas. As contas de demonstração são entregues separadamente aos docentes, não no repositório.

### Código-fonte

Pré-requisitos: Flutter SDK com Dart compatível com `^3.13.4`, Android SDK, Git e um dispositivo Android ou emulador. A partir da raiz do repositório:

```sh
flutter doctor
flutter pub get
flutter devices
flutter run
```

Para gerar um APK de release:

```sh
flutter build apk --release
```

Resultado esperado: `build/app/outputs/flutter-apk/app-release.apk`.

### Backend

O projeto usa Supabase (PostgreSQL, Auth e Realtime). A escolha permite integrar autenticação, dados relacionais, políticas RLS, operações RPC e subscrições em tempo real num único backend.

A ligação encontra-se configurada em `lib/env.dart`, utilizada por `lib/main.dart`. Para utilizar outro projeto Supabase, substituir o URL e a chave pública de cliente pelos valores desse projeto, nunca por uma chave secreta ou privilegiada. O backend utilizado na avaliação deve permanecer disponível. Configurar a autenticação por email e permitir o redirecionamento `thelastshift://auth-callback` para recuperação da palavra-passe, em conformidade com a configuração Android.

A pasta `supabase/` contém referências exportadas do backend. A exportação manual é documental: não constitui um backup integral nem uma migração cujo restauro tenha sido validado. Para reconstruir o backend, criar as tabelas, restrições, funções, triggers, políticas, permissões e publicação Realtime equivalentes num projeto novo, preencher as noites e a configuração inicial e configurar Auth. Não executar os ficheiros isoladamente na base de dados em produção. As contas de teste e os dados pessoais não fazem parte da exportação.

### Modelo de dados

| Tabela | Finalidade |
|---|---|
| `profiles` | Perfil, papel e estado de bloqueio; associado ao utilizador de Auth. |
| `nights` | As três noites, respetiva ordem e dificuldade. |
| `player_progress` | Progressão e desbloqueio de noites por jogador. |
| `scores` | Pontuações, tarefas concluídas, resultado e identificador da partida. |
| `game_balance_settings` | Multiplicadores de velocidade e consumo de energia, via RPC. |
| `game_settings` | Configuração anterior preservada no backend. |
| `game_notifications` | Notificações individuais, tipo, destino e estado de leitura. |

As sete tabelas têm RLS ativo. As nove políticas e as quinze funções foram verificadas no Supabase. Operações privilegiadas verificam o papel administrativo no servidor; a submissão de resultados usa RPC e identificador de partida para evitar duplicações. O ranking considera as melhores pontuações e exclui jogadores bloqueados. O cliente não é uma autoridade de simulação independente: não existe proteção completa contra resultados plausíveis fabricados por um cliente modificado.

## Arquitetura

A interface Flutter utiliza Material e navegação declarativa com `go_router`. `Provider` e `ChangeNotifier` centralizam o estado de autenticação/perfil. A escolha de Provider permite disponibilizar o estado partilhado à árvore de widgets e reagir a mudanças de sessão, sem duplicar o estado entre ecrãs. O estado local da interface é gerido nos widgets e a lógica temporal do jogo por componentes e notificadores próprios. Os serviços isolam o acesso ao Supabase e ao áudio; os modelos representam os dados recebidos. Flame executa a lógica 2D, com overlays Flutter para controlos, HUD, tarefas, pausa e resultado.

```text
lib/
  main.dart             Inicialização, aplicação e ciclo de vida
  env.dart              Configuração pública do Supabase
  game/                 Motor Flame, personagens, IA, energia, tempo e dificuldade
  models/               Perfil, noite, ranking e notificações
  providers/            AuthProvider
  router/               Rotas declarativas e proteção de acesso
  screens/              Ecrãs Flutter e interfaces do jogo/administração
  services/             Autenticação, dados, resultados, administração e áudio
  widgets/              Componentes visuais reutilizáveis
assets/
  images/               Guardas, cenários e animatronics
  audio/                Ambiente e efeitos sonoros
android/                Configuração Android, ícone e deep link
test/                   Testes unitários e de widget
supabase/               Referências do backend
```

O jogo divide o espaço em salas ligadas por transições em vez de uma única câmara de deslocamento contínuo. As câmaras de segurança constituem uma mecânica de vigilância distinta da câmara de renderização do motor Flame. Esta divisão simplifica a navegação em ecrãs móveis e permite explorar um espaço superior ao de uma única sala.

## Dependências

Restrições declaradas no `pubspec.yaml` (as versões resolvidas encontram-se em `pubspec.lock`).

| Package | Versão declarada | Utilização |
|---|---|---|
| `flutter` | SDK | Interface e integração Android |
| `cupertino_icons` | ^1.0.8 | Ícones |
| `supabase_flutter` | ^2.18.3 | Auth, PostgreSQL, RPC e Realtime |
| `provider` | ^6.1.5+1 | Estado de autenticação |
| `go_router` | ^18.1.4 | Rotas e redirecionamentos |
| `flame` | ^1.38.2 | Motor de jogo 2D |
| `audioplayers` | ^6.8.1 | Ambiente e efeitos sonoros |
| `uuid` | ^4.7.0 | Identificadores de partidas |
| `shared_preferences` | ^2.5.6 | Preferência de áudio |
| `share_plus` | ^13.3.1 | Partilha nativa |
| `flutter_test` | SDK | Testes automatizados |
| `flutter_lints` | ^6.0.0 | Análise estática |

## Requisitos do enunciado

Estado baseado na implementação e nos testes comunicados durante o desenvolvimento; não constitui classificação oficial dos docentes.

| ID | Estado | Implementação |
|---|---|---|
| RC1 | Implementado | `auth_service.dart`, `auth_provider.dart`, login, registo e recuperação de palavra-passe; Supabase Auth. |
| RC2 | Implementado | `profile.dart`, `auth_provider.dart`, jogador e administrador. |
| RC3 | Implementado | RLS, funções RPC e `is_admin()` no Supabase; proteção de perfis e resultados. |
| RC4 | Implementado | `admin_dashboard_screen.dart`, `admin_users_screen.dart`, `admin_scores_screen.dart`, `admin_game_settings_screen.dart`; gestão de perfis, conteúdo e quatro indicadores. |
| RC5 | Implementado | Ranking com atualização manual/pull-to-refresh e notificações com Realtime; `game_service.dart`, `notification_service.dart`. |
| RC6 | Parcial | Notificação automática de desbloqueio de noite, avisos administrativos e navegação para o ecrã relevante; `game_notifications`, `notifications_screen.dart`, `admin_notifications_screen.dart`. Realtime interno, sem FCM ou push do sistema com a aplicação encerrada. |
| RC7 | Implementado | `router/app_router.dart`: `go_router`, rotas protegidas por autenticação e papel. |
| RC8 | Implementado | `providers/auth_provider.dart`, Provider/ChangeNotifier e justificação na arquitetura. |
| RC9 | Implementado com limites | Formulários, carregamento, listas vazias e erros; teste de perda/recuperação de rede no ranking. Sem sincronização offline integral. |
| RC10 | Implementado | `game_screen.dart`, `share_plus`: partilha nativa de pontuação. |
| RC11 | Implementado | `test/unit/game_logic_test.dart` (8 testes), `test/widget/settings_about_test.dart` (2 testes). |
| RC12 | Implementado | Histórico Git incremental; pesquisa de padrões de credenciais privadas sem correspondências, antes da documentação final. Não equivale a auditoria exaustiva. |
| B1 | Implementado | Login, registo, menu, perfil, ranking, definições e vários ecrãs administrativos em `screens/`. |
| B2 | Implementado | Jogador e administrador, com permissões distintas. |
| B3 | Implementado | `main_menu_screen.dart`, `game_screen.dart`: partida, pausa, resultado, pontuação e reinício. |
| B4 | Implementado | `night_selection_screen.dart`, `night_difficulty.dart`: três noites de dificuldade distinta. |
| B5 | Implementado com justificação | `the_last_shift_game.dart`, `animated_guard.dart`, `animatronic.dart`, `game_screen.dart`: sprites, colisões, input tátil, overlays e salas interligadas; opção de arquitetura de espaço explicada acima. |
| B6 | Implementado | `menu_audio_service.dart`, `game_audio_service.dart`, `settings_screen.dart`: ambiente sonoro e efeitos com silêncio persistente; ambiente sonoro em vez de banda sonora musical convencional. |
| B7 | Implementado | `submit_game_result`, `get_leaderboard`, `game_result_service.dart`, `leaderboard_screen.dart`, `profile_screen.dart`: pontuação, progresso, top 10 e posição própria. A apresentação fora do top 10 ainda não foi confirmada com mais de dez jogadores em teste. |
| B8 | Implementado | `admin_game_service.dart`, gestão de pontuações, multiplicadores remotos de velocidade e energia. |
| B9 | Implementado internamente | `notify_night_unlocked`, `notification_service.dart`: aviso quando uma noite é desbloqueada. |
| B10 | Parcial | Créditos no README e em `about_screen.dart`; existem personagens e áudios de terceiros sem licença de redistribuição confirmada. |

## Testes

```sh
flutter analyze
flutter test --reporter expanded
```

Foram aprovados oito testes unitários (temporizador, energia, dificuldade, configuração remota e modelo de notificação) e dois testes de widget (definições e Sobre/licenças). Foram também realizados testes manuais em Android, incluindo autenticação, bloqueio/desbloqueio, ranking sem rede e recuperação, navegação, áudio, preferências e partilha. A pesquisa por padrões de segredos no Git não encontrou correspondências antes da documentação. Os testes não constituem validação integral de segurança nem incluem um restauro completo do backend.

## Capturas de ecrã

<!-- Substituir/confirmar os caminhos com capturas reais antes da entrega. -->
| Menu principal | Partida |
|---|---|
| ![Menu principal](docs/screenshots/menu.png) | ![Partida](docs/screenshots/jogo.png) |

| Ranking | Administração |
|---|---|
| ![Ranking](docs/screenshots/ranking.png) | ![Administração](docs/screenshots/admin.png) |

## Créditos e direitos de autor

Projeto académico independente, não oficial e sem fins comerciais. Five Nights at Freddy's foi criado por Scott Cawthon. Não existe afiliação oficial com a franquia.

| Recursos | Origem |
|---|---|
| `assets/images/characters/`, `assets/images/scenarios/` | Gerados com ChatGPT para o projeto. |
| `assets/images/animatronics/` | Sprites gerados com ChatGPT, representando personagens de FNAF; direitos das personagens pertencem aos respetivos titulares. |
| Ícone Android | Gráfico vetorial criado com apoio do ChatGPT. |
| `menu_ambience.wav`, `menu_click.wav`, `menu_start.wav`, `game_ambience.wav`, `camera_static.wav`, `power_failure.wav` | Sons criados com apoio do ChatGPT e síntese digital. |
| `freddy_laugh_1.mp3`, `freddy_laugh_2.mp3`, `freddy_laugh_3.mp3`, `jumpscare_*.wav` | Provenientes de FNAF, segundo a identificação da autora; licença de redistribuição não confirmada. |

A atribuição de créditos não concede autorização de redistribuição. Não se declara uma licença compatível para os recursos de terceiros. Consultar as licenças de software no ecrã Sobre. A documentação técnica abaixo foi utilizada como referência; não se afirma que tenha sido copiado código desses sites. Caso tenha sido adaptado código de terceiros, identificar a fonte também nos comentários correspondentes.

## Utilização de inteligência artificial

Foi utilizado ChatGPT de forma extensa como apoio à conceção, implementação e revisão de código Dart/Flutter/Flame, SQL, scripts PowerShell, testes, resolução de erros, recursos gráficos e sonoros e documentação. A estudante integrou as alterações, executou os testes e tomou decisões sobre funcionalidades. Consultar [UTILIZACAO_DE_IA.md](UTILIZACAO_DE_IA.md) para o registo detalhado; não se afirma que todo o código tenha sido escrito autonomamente.

## Referências técnicas

- [Flutter](https://docs.flutter.dev/)
- [Flame](https://docs.flame-engine.org/)
- [Supabase](https://supabase.com/docs)
- [Supabase RLS](https://supabase.com/docs/guides/database/postgres/row-level-security)
- [PostgreSQL](https://www.postgresql.org/docs/)
- [Provider](https://pub.dev/packages/provider)
- [go_router](https://pub.dev/packages/go_router)
- [audioplayers](https://pub.dev/packages/audioplayers)
- [shared_preferences](https://pub.dev/packages/shared_preferences)
- [share_plus](https://pub.dev/packages/share_plus)
- [Five Nights at Freddy's — Steam](https://store.steampowered.com/app/319510/Five_Nights_at_Freddys/)

Enunciado de Programação para Mobilidade, ISCTE, 2026/2027, secções 3, 5, 7 e 9.
