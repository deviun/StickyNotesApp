# Стикеры

Плавающий жёлтый стикер для macOS. Окно всегда поверх других окон. Заметки сохраняются автоматически.

## Что умеет

- Плавающее окно поверх всех приложений и на всех рабочих столах.
- Фон стикера — полупрозрачное жёлтое стекло с размытием того, что за окном.
- Кнопка-пин включает и выключает режим «поверх всех окон». По умолчанию режим включён, состояние сохраняется.
- Кнопка «−» сворачивает стикер в маленькую жёлтую точку. Точка появляется там, где был клик.
- Точку можно перетащить. Нажми на неё — стикер вернётся. Если точку сдвинули, стикер раскроется у точки.
- Режим «поверх всех окон» у точки такой же, как у стикера.
- Размер окна меняется за любой угол или край. Пропорции могут быть любыми, минимум — 240×190.
- Шрифт подстраивается под текст и площадь стикера: короткий текст крупнее, при сжатии окна шрифт уменьшается.
- Текст старается поместиться без прокрутки. Для очень длинных заметок остаётся минимальный шрифт 9 pt и прокрутка.
- Кнопка «+» создаёт заметку, ставит её первой в списке и показывает на стикере.
- Если пустая заметка уже есть, «+» открывает её и не создаёт вторую.
- Кнопка «+» в поповере тоже не создаёт вторую пустую заметку.
- Кнопка «Удалить все» внизу поповера удаляет все заметки и оставляет одну пустую. Если пустая уже была, она сохраняется.
- Кнопка списка открывает поповер со всеми заметками.
- В поповере можно выбрать заметку, перетащить её за ручку для смены порядка, править текст прямо в строке, удалить заметку.
- Горячие клавиши: `⌘N` — новая заметка, `⌘L` — поповер заметок.

## Скриншоты

![Стикер с заметкой](docs/screenshots/02-sticker-note.png)

![Список заметок и правка прямо в строке](docs/screenshots/05-notes-popover.png)

| Пустая заметка | Компактная точка |
|:---:|:---:|
| ![Пустая заметка](docs/screenshots/01-sticker-empty.png) | ![Компактная точка](docs/screenshots/04-compact-dot.png) |

Длинный текст автоматически уменьшается:

![Длинный текст на стикере](docs/screenshots/03-sticker-long-text.png)

## Запуск

```bash
cd ~/dev/StickyNotes
make run
```

`make run` собирает `build/StickyNotes.app` и открывает его.

## Сборка

Требования:

- macOS 14+.
- Xcode Command Line Tools со Swift 5.9+.
- `hdiutil` для DMG (входит в macOS).
- Python, Pillow и numpy — только для пересборки иконки.

Собрать приложение:

```bash
make app
```

Результат: `build/StickyNotes.app`. Сборка подписывается ad-hoc.

Запустить локально:

```bash
make run
```

Текущая сборка — `arm64`, под архитектуру этой машины. Для Intel Mac нужна отдельная сборка под `x86_64` или universal-бинарник: скрипт собирает под архитектуру текущей машины.

Версия приложения хранится в `Info.plist`:

```bash
/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Info.plist
```

Перед релизом обновите версии:

```bash
/usr/libexec/PlistBuddy -c 'Set :CFBundleShortVersionString 1.0' Info.plist
/usr/libexec/PlistBuddy -c 'Set :CFBundleVersion 1' Info.plist
```

## DMG

Собрать DMG:

```bash
make dmg
```

Результат: `build/StickyNotes-1.0.dmg`.

Скрипт `scripts/build-dmg.sh`:

- берёт версию из `Info.plist`;
- копирует `StickyNotes.app`;
- добавляет ссылку на `/Applications`;
- проверяет, что образ монтируется, приложение внутри и подпись валидна;
- печатает SHA-256.

Можно передать версию вручную:

```bash
bash scripts/build-dmg.sh 1.1
```

Проверить файл и контрольную сумму:

```bash
shasum -a 256 build/StickyNotes-1.0.dmg
```

### Установка из DMG

1. Откройте DMG.
2. Перетащите `StickyNotes.app` в `Applications`.
3. Извлеките DMG.
4. Запустите приложение.

## Подпись и нотаризация

`make app` подписывает приложение ad-hoc. Этого достаточно для локального запуска. Для распространения через GitHub Release нужен Apple Developer ID и нотаризация. Без них macOS может заблокировать скачанное приложение.

Сейчас на машине нет сертификатов. Для ad-hoc сборки пользователь может открыть приложение так:

- правый клик по `StickyNotes.app` → «Открыть»;
- или System Settings → Privacy & Security → «Open Anyway»;
- или снять quarantine:

```bash
xattr -dr com.apple.quarantine /Applications/StickyNotes.app
```

Если есть Developer ID, подпишите приложение до создания DMG:

```bash
IDENTITY="Developer ID Application: Anton Danilov (TEAMID)"

make app
codesign --force --options runtime --timestamp --sign "$IDENTITY" build/StickyNotes.app
codesign --verify --deep --strict --verbose=2 build/StickyNotes.app

bash scripts/build-dmg.sh
codesign --force --sign "$IDENTITY" build/StickyNotes-1.0.dmg
```

Нотаризация DMG:

```bash
xcrun notarytool store-credentials "AC_PASSWORD" \
  --apple-id "hello@deviun.me" \
  --team-id "TEAMID" \
  --password "app-specific-password"

xcrun notarytool submit build/StickyNotes-1.0.dmg \
  --keychain-profile "AC_PASSWORD" \
  --wait

xcrun stapler staple build/StickyNotes-1.0.dmg
xcrun stapler validate build/StickyNotes-1.0.dmg

spctl --assess --type open --context context:primary-signature -v build/StickyNotes-1.0.dmg
```

В GitHub Actions подпись и нотаризация не настроены: workflow собирает ad-hoc DMG. Для подписанного CI-релиза добавьте сертификат и пароль в Secrets.

## Публикация релиза

DMG не коммитится в git. Его прикладывают к GitHub Release как asset. Перед публикацией обновите версию в `Info.plist`, соберите DMG и создайте тег. В примерах ниже версия — `1.0`, тег — `v1.0`, файл — `build/StickyNotes-1.0.dmg`.

Добавьте контрольную сумму в описание релиза:

```bash
shasum -a 256 build/StickyNotes-1.0.dmg
```

### Способ 1. Через сайт GitHub

1. Откройте https://github.com/deviun/StickyNotesApp/releases/new
2. Укажите тег `v1.0` и ветку `master`.
3. Заполните заголовок и описание.
4. Прикрепите `build/StickyNotes-1.0.dmg` в «Attach binaries».
5. Нажмите «Publish release». Для проверки можно сохранить черновик.

### Способ 2. GitHub CLI

Установите и авторизуйте `gh`:

```bash
brew install gh
gh auth login
```

Создать релиз вместе с DMG:

```bash
gh release create v1.0 build/StickyNotes-1.0.dmg \
  --repo deviun/StickyNotesApp \
  --title "Стикеры 1.0" \
  --notes "Первый релиз."
```

Добавить DMG в уже существующий релиз:

```bash
gh release upload v1.0 build/StickyNotes-1.0.dmg \
  --repo deviun/StickyNotesApp
```

Для черновика добавьте `--draft`.

### Способ 3. GitHub REST API

Нужен fine-grained token с доступом к репозиторию и правом `Contents: Read and write`. Также нужен `jq`:

```bash
brew install jq
```

Создание релиза и загрузка asset:

```bash
export GITHUB_TOKEN="github_pat_..."
REPO="deviun/StickyNotesApp"
TAG="v1.0"
DMG="build/StickyNotes-1.0.dmg"

RELEASE=$(curl -sS -X POST \
  -H "Authorization: Bearer $GITHUB_TOKEN" \
  -H "Accept: application/vnd.github+json" \
  -H "X-GitHub-Api-Version: 2022-11-28" \
  "https://api.github.com/repos/$REPO/releases" \
  -d "{\"tag_name\":\"$TAG\",\"target_commitish\":\"master\",\"name\":\"Стикеры 1.0\",\"draft\":false,\"prerelease\":false}")

UPLOAD_URL=$(printf '%s' "$RELEASE" | jq -r '.upload_url' | sed 's/{.*//')

curl -sS -X POST \
  -H "Authorization: Bearer $GITHUB_TOKEN" \
  -H "Content-Type: application/octet-stream" \
  --data-binary @"$DMG" \
  "$UPLOAD_URL?name=StickyNotes-1.0.dmg"
```

Для черновика поставьте `"draft":true`. Токен не коммитьте в репозиторий.

### Способ 4. GitHub Actions

В репозитории есть `.github/workflows/release.yml`. Workflow запускается по тегу `v*`, собирает DMG через `make dmg` и публикует его в GitHub Release.

```bash
git tag v1.0
git push origin v1.0
```

Workflow использует `GITHUB_TOKEN` с правом `contents: write`, генерирует release notes и прикладывает все файлы `build/*.dmg`. Сборка в CI получается ad-hoc; для подписи и нотаризации добавьте Secrets и шаги в workflow.

## Иконка

Готовая иконка лежит в `Resources/AppIcon.icns`. Исходник — `Resources/AppIcon.png`.

Пересобрать иконку:

```bash
python3 scripts/make-icon.py
```

Для скрипта нужны Python, Pillow и numpy.

## Где лежат данные

`~/Library/Application Support/StickyNotes/notes.json`

Если файл повреждён, приложение сохранит его рядом с суффиксом `.broken.json` и начнёт с пустой заметки.

## Управление

- Тяните стикер за верхнюю полосу или за пустое место.
- Тяните за угол или край, чтобы изменить размер.
- Нажмите на «−» справа, чтобы свернуть стикер в точку в месте клика.
- Перетащите жёлтую точку, если её надо переместить.
- Нажмите на жёлтую точку, чтобы развернуть стикер обратно.
- Скроллбар у текста скрыт. Прокрутка работает колесом или трекпадом.
- Нажмите на пин справа снизу, чтобы отключить или включить режим «поверх всех окон».
- Нажмите на заметку в поповере, чтобы показать её на стикере.
- Нажмите на карандаш, чтобы править заметку прямо в строке. Изменения сохраняются сразу.
- Нажмите на корзину, чтобы удалить заметку. Приложение подтвердит удаление.
- Нажмите «Удалить все» внизу поповера, чтобы удалить все заметки. Подтвердите действие.
