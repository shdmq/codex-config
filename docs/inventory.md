# Состав профиля

Снимок на 17 декабря 2026 года. В manifests/skills.json перечислены навыки владельца и системные файлы. В manifests/plugins.json указаны обнаруженные пакеты, версии кэша и навыки. null означает отсутствие явного флага в config.toml. Присутствие файла не доказывает запуск. В manifests/bundle.json записаны SHA-256 архива и деревьев, в plugins-pinned.json закреплены три источника плагинов.

| Компонент | Состояние источника |
|---|---|
| Git 2.56.1.windows.2, GitHub CLI 2.106.1, WinGet 1.30.320 | Установлены в Windows. Для нового ПК используются официальные пакеты WinGet |
| Node 26.15.0, npm 11.21.3 | Системная установка. В сеансе Codex первым найден Node 24.22.3. Для чистого ПК используется LTS |
| Python 3.12.14, PowerShell 7.6.9 | Среда Codex. Скрипту требуется Python с tomllib, на новом ПК устанавливается 3.12, если подходящего нет |
| Codex Desktop 26.1212.4238.0, CLI 0.178.0-alpha.5 | Вход ChatGPT на каждом ПК. Отдельная копия CLI не требуется при доступности встроенной |
| [Superpowers](https://github.com/obra/superpowers/tree/522986dabe61efd8bee711a6ffe30df679cf6195) | Локальная ссылка на чистое дерево Git. На ноутбуке восстанавливаются файлы, без ссылки на другой ПК |
| [Taste 2.5.1](https://github.com/Leonxlnx/taste-skill/tree/952435f63acece7d2fcb4b4d3c1786c1c43603e0), [Impeccable 0.1.42](https://github.com/pbakaus/impeccable/tree/7efd9bf86511882e37af0789bace20ea5177b1b1) | Исходники предыдущей установки. SHA-256 Windows-движка Impeccable совпал со штатной ведомостью |
| [UI/UX Pro Max](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill/tree/8b1c52645dde6310ec1e2635b26ee59cd54a28c1), [SEO](https://github.com/AgriciDaniel/chatgpt-seo/tree/9a644f68d39d242a7a41a0017f7286dd0512fc3b) | Сохраняется фактическая локальная версия с исправлениями. Для SEO устанавливаются core-зависимости. PDF, OCR, браузеры и интеграции требуют отдельных проверок |
| [Caveman](https://github.com/JuliusBrussee/caveman/tree/c5fea1e0b4f1a619f1c92f0ca5faa78d746bff97), [Find Skills](https://github.com/vercel-labs/skills/tree/6b41c00e66d6dae00ee80af147b7b75390435e6a) | Ревизии локального файла установки |
| banner-design, brand, design, design-system, slides, ui-styling | Исходные адреса не подтверждены. Используется только личный локальный снимок |
| [Ponytail](https://github.com/DietrichGebert/ponytail) 5.4.0, [Context Mode](https://github.com/mksglu/context-mode) 2.2.21, [Unslop](https://github.com/0design/unslop-skill) 1.0.3 | Установка через Codex plugin. Для Unslop сохранены локальный helper и исправленный lock-файл |
| RTK 1.3.0, Context7 MCP 4.9.9, Task Master AI 0.43.1 | Локальная копия RTK с контрольной суммой. Пакеты @upstash/context7-mcp и task-master-ai устанавливаются через npm без install-скриптов |
| CodeRabbit CLI 0.9.9, Claude Code Router 3.1.6 | Дополнительные компоненты домашнего ПК. Автоматически не подключаются. Для маршрутизатора нет проверенной настройки провайдера |

## Границы переноса

Общие правила берутся из templates/AGENTS.md.in с подстановкой домашнего каталога. Параметры модели добавляются только в пустые настройки при наличии модели и Medium в локальном каталоге. При конфликте инструкций или hooks сохраняется местная версия. В config.toml добавляются только отсутствующие секции поддержанных MCP. Профиль не заменяет другие параметры, режимы подтверждения и sandbox.

Размещение программ, PATH, разрешения, проверка доверия, входы, ключи и настройка подключения телефона остаются локальными. Системные навыки, служебные плагины, node_repl, внутренние кэши, модели, базы и сессии управляются приложением. Доступ к Plus, облачным задачам и уже подключённым сервисам определяется аккаунтом и рабочей областью. Повторный вход и выдача разрешений могут потребоваться. Автоматическое совпадение локальных файлов между устройствами не предполагается.
