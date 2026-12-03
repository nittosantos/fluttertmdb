# Filmes TMDB

Aplicativo Flutter da atividade de PDM2. Consulta os próximos lançamentos na [API The Movie Database](https://developer.themoviedb.org/docs/getting-started) e, com uma sessão do usuário, adiciona favoritos e registra ou remove avaliações.

A chave da API não fica no código. Ela entra só na compilação, pelo arquivo `secrets.json`, que está no `.gitignore`.

## Endpoints

| Uso na interface | Método | Endpoint |
| --- | --- | --- |
| Lista de próximos lançamentos | `GET` | `/movie/upcoming` |
| Entrar (token, validação e sessão) | `GET` / `POST` | `/authentication/token/new`, `/authentication/token/validate_with_login`, `/authentication/session/new` |
| Identificar a conta | `GET` | `/account` |
| Adicionar ou remover favorito | `POST` | `/account/{account_id}/favorite` |
| Avaliar | `POST` | `/movie/{movie_id}/rating` |
| Remover avaliação | `DELETE` | `/movie/{movie_id}/rating` |
| Estado do filme na conta (coração e nota já salvos) | `GET` | `/movie/{movie_id}/account_states` |
| Favoritos já existentes, para atualizar a lista | `GET` | `/account/{account_id}/favorite/movies` |
| Encerrar sessão na TMDB | `DELETE` | `/authentication/session` |

A nota aceita vai de 0,5 a 10,0, de meio em meio. Favoritar envia `media_type: movie`. O mesmo `POST` com `favorite: false` tira o filme da lista.

## Como executar

1. Crie uma conta em [themoviedb.org](https://www.themoviedb.org/signup) e peça uma API Key em [Settings → API](https://www.themoviedb.org/settings/api). Use a **API Key** (v3). O Read Access Token, se for o que você tiver, também serve: o app reconhece o token que começa com `eyJ` e o manda como Bearer.
2. Copie o exemplo e cole a chave:

```bash
cp secrets.example.json secrets.json
```

3. Rode:

```bash
flutter pub get
flutter run --dart-define-from-file=secrets.json
```

No Chrome:

```bash
flutter run -d chrome --dart-define-from-file=secrets.json
```

Testes e análise, que não precisam da chave:

```bash
flutter test
flutter analyze
```

É preciso internet para a lista, as imagens e o login.

## Como testar na interface

1. Abra o app e espere a lista. Cada item mostra pôster, título e data de lançamento. Puxe a tela para atualizar. Role até o fim para carregar a página seguinte.
2. Toque em **Entrar** e use o usuário e a senha da TMDB. A senha não é gravada. O nome de usuário aparece na barra e a sessão fica no aparelho.
3. Toque no coração de um filme. O ícone fica preenchido e um aviso confirma a inclusão nos favoritos. Toque de novo para remover.
4. Abra o filme. Ajuste a nota entre 0,5 e 10 e toque em **Salvar nota**. O texto da nota atual muda e um aviso confirma.
5. Toque em **Remover avaliação**. A nota some e um aviso confirma.
6. Sem login, o coração abre a tela de entrada e a ficha do filme pede para entrar antes de favoritar ou avaliar.
7. Desligue a internet e atualize a lista para ver o estado de erro e o botão de nova tentativa. Em **Sair**, a sessão local é apagada.

## Arquitetura

```text
lib/
  main.dart                         # chave, Dio, sessão e controllers
  app.dart                          # MaterialApp e providers
  core/                             # configuração, Dio, erros, nota e tema
  data/models                       # filme, página, sessão e estado da conta
  data/api                          # chamadas HTTP
  data/repositories                 # contrato usado pelas telas, via controllers
  data/local                        # sessão em SharedPreferences
  state/                            # login, lista e ações do filme
  presentation/screens              # lançamentos, ficha e login
  presentation/widgets              # cartão, pôster e estados visuais
```

A tela só observa `ChangeNotifier`. A lista fica em carregando, sucesso, vazio ou erro. Favorito, nota e exclusão desabilitam o botão enquanto a chamada não termina e mostram o resultado num aviso. Tempo esgotado, falta de internet, chave inválida e senha incorreta viram mensagens em português.
