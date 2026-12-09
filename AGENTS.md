# Стикеры: локальные инструкции для агентов

## Версия

Версия хранится в `Info.plist`:

- `CFBundleShortVersionString` — версия релиза;
- `CFBundleVersion` — номер сборки, увеличивайте при каждой сборке.

Изменить версию:

```bash
/usr/libexec/PlistBuddy -c 'Set :CFBundleShortVersionString 1.2' Info.plist
/usr/libexec/PlistBuddy -c 'Set :CFBundleVersion 2' Info.plist
```

`make app` вшивает версию в `build/StickyNotes.app`. `make dmg` берёт её для имени файла: `build/StickyNotes-1.2.dmg`.

## Выпуск релиза

0. Закоммитьте и запушьте все изменения. Перед релизом дерево должно быть чистым, кроме правки версии.
1. Обновите версию в `Info.plist` и номер сборки. Тег должен совпадать с версией: `v1.2` для `1.2`.
2. Соберите приложение и DMG:

```bash
make app
make dmg
```

3. Проверьте контрольную сумму:

```bash
shasum -a 256 build/StickyNotes-1.2.dmg
```

4. Закоммитьте версию и запушьте ветку:

```bash
git add Info.plist
git commit -m "chore(release): 1.2"
git push origin master
```

5. Поставьте тег и запушьте его:

```bash
git tag v1.2
git push origin v1.2
```

Тег `v*` запускает `.github/workflows/release.yml`. Workflow собирает DMG и создаёт GitHub Release с файлом `build/*.dmg`. Описание релиза генерируется автоматически.

Проверка:

```bash
git tag --points-at HEAD
git ls-remote --tags origin v1.2
```

## Ограничения

- Подпись ad-hoc, без Developer ID и нотаризации.
- Сборка arm64.
- DMG не коммитится.
- Ручные способы публикации и подпись описаны в `Developer.md`.
