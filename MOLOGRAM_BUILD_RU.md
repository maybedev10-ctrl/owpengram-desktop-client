# MoloGram — ребилд ПК-клиента через GitHub Actions

Этот комплект собирает **MoloGram.exe** (Windows x64) из исходников форка
`owpengram/owpengram-desktop-client` (это и есть база текущего `Monogram.exe`),
переименовывает бренд в **MoloGram** и вшивает **наш сервер gramsrv** как
дефолтный. Всё происходит на GitHub Actions — локальный Visual Studio и ~40 GB
на диске не нужны.

## Что «переносится» на самом деле

`MadnessGram.exe` = закрытый форк **XiroGram 7.4.1**. Его исходников нет ни на
диске, ни на GitHub (поиск `XiroGram`/`MadnessGram` даёт только ботов), поэтому
дословно «слить код XiroGram в MoloGram» невозможно.

Но все «системы», которые вы видите в XiroGram — **Star Gifts, TON-кошелёк,
Credits/Earn, AI Compose, Stories, Communities, Broadcast/Livestream, Share
Themes, Passkeys, Todo, Rich Tasks, Premium, реакции** — это **серверные фичи
gramsrv/telesrv**, которые клиент потребляет по MTProto. Они уже:
- работают на нашем сервере (`C:\gramsrv`, поднят, DC 2, порт 2398);
- полностью реализованы в исходниках `owpengram-desktop-client` (блок
  `Telegram/SourceFiles/...`: `star_gift_*`, `data_user_wallet_card`, `compose_ai`,
  `credits`, `broadcast`, `share_themes`, `passkeys` и т.д.).

То есть ребилд OwpenGram-линии под бренд MoloGram + наш сервер **уже даёт все
эти системы**. Уникальные UI-мелочи XiroGram (если они есть) портируются
отдельными патчами — для них нужен git-репозиторий XiroGram.

## Шаг 1. Форк

1. Откройте https://github.com/owpengram/owpengram-desktop-client
2. Кнопка **Fork** → создайте `ВАШ_USER/owpengram-desktop-client`.
   Репо GPL-3.0, форк легален. Держите его **публичным** — тогда Windows-runnery
   бесплатны (в приватном репо Actions тарифицируется: ~$0.01/мин, полный билд
   2.5–4 ч ≈ $2–4, месячная квота Free ≈ $12).
3. В форке: вкладка **Settings → Actions → General → Workflow permissions** →
   **Read and write permissions** (нужно для публикации Release).

## Шаг 2. Положить комплект в форк

Скопируйте структуру из `C:\MoloGram\` в **корень** вашего форка:

```
.github/workflows/build-mologram.yml
tools/mologram-branding.ps1
MOLOGRAM_BUILD_RU.md   (этот файл)
```

Можно через веб-интерфейс GitHub (Add file → Upload files) или локально:

```powershell
git clone https://github.com/<ВАШ_USER>/owpengram-desktop-client.git C:\mg
Copy-Item -Recurse -Force C:\MoloGram\.github C:\mg\
Copy-Item -Recurse -Force C:\MoloGram\tools   C:\mg\
Copy-Item -Force C:\MoloGram\MOLOGRAM_BUILD_RU.md C:\mg\
cd C:\mg
git add .github tools MOLOGRAM_BUILD_RU.md
git commit -m "MoloGram: GitHub Actions rebuild (branding + gramsrv default)"
git push
```

## Шаг 3. Секреты (необязательно, но рекомендуется)

**Settings → Secrets and variables → Actions → New repository secret:**

| Secret | Зачем |
|---|---|
| `MOLOGRAM_API_ID` | ваш api_id для входа (my.telegram.org/apps или ваш gramsrv) |
| `MOLOGRAM_API_HASH` | ваш api_hash |

Если не задать — сборка использует тестовые креды скрипта (`api_id 17349`);
вход в Telegram-сеть по ним может не работать, но к нашему gramsrv тестовые
креды подходят (сервер не проверяет api_id строго в dev-режиме).

## Шаг 4. Запуск сборки

**Actions → “Build MoloGram (Windows x64)” → Run workflow** с параметрами:

| Поле | Значение | Пояснение |
|---|---|---|
| configuration | `Release` | Debug в 5–15 раз медленнее |
| release_number | `0` | 0 = локальный билд **без** самообновления (не тянет чужие релизы owpengram). Для апдейта нужен свой репо-тег `O<n>` |
| server_host | `127.0.0.1` | вшивается как дефолт в `owpengram_servers.cpp` |
| server_port | `2398` | MTProto-порт нашего gramsrv |
| make_installer | ✔ | дополнительно пакует `MoloGram-setup-x64.exe` |
| upload_release | ✔ | публикует Release с ассетами |

> `127.0.0.1` работает только на той машине, где крутится gramsrv. Для доступа с
> других устройств поставьте LAN/публичный IP сервера (и откройте порт).

## Шаг 5. Забрать клиент

После зелёного галочки (≈2.5–4 ч при первом запуске, т.к. Qt/FFmpeg собираются
с нуля; дальше кэш `Libraries` ускоряет до ~40–60 мин):

- **Actions → бег → Artifacts → `MoloGram-Release-x64`** — portable `MoloGram.exe`;
- или **Code → Releases → `mologram-...`** — `MoloGram.exe` + `MoloGram-setup-x64.exe`.

## Шаг 6. Первый вход (наш сервер + данные)

1. Запустите `MoloGram.exe`.
2. На экране выбора сервера → **➕ Add server** → `127.0.0.1:2398`
   (или сразу выберите встроенный профиль MoloGram, если задали host/port выше).
   RSA/DC подтянутся сами с `/owpengram/server-info` (DC 2).
3. Вход: телефон вашего аккаунта на gramsrv (например `1` = `hvh`), код подтверждения —
   **локальный dev-код сервера** (сейчас `1234`, см. `C:\gramsrv\.env`).
4. Диалоги/сообщения/gifts/кошелёк подтянутся с сервера — данные живут в БД
   gramsrv, а не в `tdata`, поэтому миграция профиля между форками не нужна.

## Что делает пайплайн (порядок шагов)

1. Выбирает диск с максимумом свободного места (C:/D:) → `<disk>:\MoloBuild`.
2. `setup-python 3.10` (prepare-скрипты требуют Python).
3. `git clone --depth 1` форка (без submodules — их подтянет сам скрипт).
4. Восстанавливает кэш `Libraries` (Qt/FFmpeg) по ключу `prepare.py`+`qt_version.py`.
5. `tools/mologram-branding.ps1` — правит **только** блок `branding_*` в
   `Telegram/CMakeLists.txt` и `.iss` инсталлера. Протокол/эндпоинты/апдейтер
   не трогаются.
6. Пишет `api_credentials.local.ps1` из секретов (если есть).
7. Ставит Inno Setup (если `make_installer`).
8. Вызывает родной `scripts/build-windows.ps1`:
   submodules → `prepare win.bat` → `configure.bat x64` (с API-кредами,
   `DESKTOP_APP_DISABLE_AUTOUPDATE=OFF`, `OWPENGRAM_BUILD=<release_number>`,
   и `-ServerHost/-ServerPort` для вшивки дефолтного сервера) → `msbuild Release`.
9. Нормализует имя exe → `MoloGram.exe`.
10. Аплоадит артефакты и (опц.) публикует Release.

## Известные риски первого запуска

- **Время/объём:** `prepare` компилирует Qt 6 статически + FFmpeg + WebRTC. На
  2-core Windows runner это 1.5–2.5 ч только prepare, затем ~1 ч линковка.
  Держите вкладку Actions открытой или смотрите лог.
- **Кэш > 10 GB:** `Libraries` может превышать бесплатные 10 GB кэша на репо —
  тогда кэш не сохранится и каждый билд будет полным. Не блокирует сборку.
- **MSVC toolset:** скрипт ищет VS 2022 (`\2022\`). На `windows-2025` стоит
  VS 2022 17.14 (MSVC 14.4x) — совпадает. Если GitHub переведёт image на VS 2026,
  `Find-VcVars` возьмёт новейший через сортировку; при ошибках линковки зафиксируйте
  `windows-2022` в `runs-on`.
- **Самообновление:** при `release_number=0` апдейтер выключен (правильно для
  локального билда). Не ставьте `N>0`, пока не завели свой тег `O<N>` в своём репо,
  иначе клиент будет смотреть релизы `owpengram/...`.

## Дальше (опционально)

- **Порт систем XiroGram:** если нужны именно UI-фичи XiroGram, которых нет в
  OwpenGram, — дайте репозиторий/исходники XiroGram, и я сделаю вторые ветки
  патчей поверх этого форка (отдельные `git am`/cherry-pick в PR).
- **Linux/macOS:** в репо есть `scripts/build-linux.sh` и `build-mac.sh` — те же
  workflow-триггеры можно расширить на `ubuntu-latest`/`macos-14`.
- **CI-сигнатура:** exe не подписаны, SmartScreen будет предупреждать
  («More info → Run anyway») — это нормально для self-build.
