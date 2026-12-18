workspace "ІС AutoValue" "Модель C4 інформаційної системи оцінки вартості та ліквідності вживаних авто (ЛР № 8)" {

    model {
        seller = person "Продавець" "Приватний продавець вживаного авто"
        head = person "Керівник мережі" "Керує мережею філій автосалону"
        engineer = person "Дата-інженер" "Відповідає за дані й ML-моделі"
        manager = person "Менеджер закупівель" "Викуповує авто для автосалону"

        autovalue = softwareSystem "ІС AutoValue" "Оцінює справедливу ринкову ціну (FMP) і ймовірність швидкого продажу (SVS) вживаних авто, стежить за цінами оголошень" {
            web = container "Веб-застосунок" "Форми оцінки, моніторингу, дашборди й звіти для всіх ролей" "TypeScript, React (SPA)" "Browser"
            api = container "API-застосунок AutoValue" "Оцінка FMP і SVS, налаштування моніторингу, звіти; автентифікація та перевірка ролей (JWT)" "Python 3.12, FastAPI" {
                group "Вхідні адаптери (REST API)" {
                    authCtl = component "Контролер автентифікації" "Вхід, видача JWT; перевірка токена й ролі для всіх запитів (UC-01, QR-08)" "FastAPI router, PyJWT"
                    valCtl = component "Контролер оцінок" "Запит на оцінку, PDF-звіт, порівняння (UC-02, UC-05, UC-06)" "FastAPI router"
                    monCtl = component "Контролер моніторингу" "Налаштування й сповіщення менеджера (UC-08, UC-09)" "FastAPI router"
                    hook = component "Приймач подій SendGrid" "Приймає статуси доставки email (UC-09, FR-14)" "FastAPI router"
                }
                group "Ядро: застосунок і домен" {
                    valMgr = component "Керування оцінкою" "Сценарій оцінки: перевірка, прогноз, аналоги, VIN, збереження (UC-02, UC-04)" "Python-модуль"
                    monMgr = component "Керування моніторингом" "Отримання, зміна й збереження налаштувань; статуси доставки (UC-08, UC-09)" "Python-модуль"
                    analogs = component "Сервіс аналогів" "Підбирає до п'яти схожих оголошень (UC-03)" "Python-модуль"
                    predict = component "Сервіс прогнозування" "FMP, діапазон і сценарії SVS за активними моделями (UC-02)" "Python, scikit-learn"
                }
                group "Інфраструктура (вихідні адаптери)" {
                    repos = component "Репозиторії" "Реалізують ІРепозиторійОцінок, ІРепозиторійМоделейПрогнозу, ІРепозиторійОголошень, ІРепозиторійНалаштувань, ІРепозиторійКористувачів; читають файли моделей (Repository)" "SQLAlchemy 2, joblib"
                    vinAdapter = component "Адаптер VIN-сервісу" "Реалізує ІСервісІсторіїАвто: ліміт, тайм-аут 1,5 с (Adapter)" "Python, httpx"
                }
            }
            worker = container "Фоновий обробник" "Нічний збір і очищення даних, перенавчання моделей, моніторинг цін, надсилання email" "Python 3.12, APScheduler"
            db = container "База даних autovalue" "13 таблиць ЛР № 4: користувачі, оголошення (Gold), моделі, оцінки, налаштування, сповіщення" "MySQL 8.4" "Database"
            files = container "Файлове сховище" "Сирі дані шару Bronze і файли навчених моделей FMP і SVS" "Каталог на диску, JSON/CSV, joblib" "Folder"
        }

        vin = softwareSystem "Сервіс перевірки VIN" "Історія авто за VIN-кодом" "External"
        sendgrid = softwareSystem "Поштовий сервіс SendGrid" "Доставка email" "External"
        market = softwareSystem "Майданчики оголошень" "AutoRia, OLX" "External"
        kaggle = softwareSystem "Датасети Kaggle" "Історичні дані продажів" "External"

        # особи -> веб-застосунок
        seller -> web "Оцінює авто, отримує PDF-звіт" "HTTPS"
        head -> web "Переглядає показники філій" "HTTPS"
        engineer -> web "Налаштовує джерела й моделі" "HTTPS"
        manager -> web "Оцінює авто, налаштовує моніторинг, читає сповіщення" "HTTPS"
        sendgrid -> manager "Доставляє листи про вигідні оголошення"

        # веб-застосунок -> компоненти API
        web -> authCtl "Вхід користувача" "JSON/HTTPS"
        web -> valCtl "Запити оцінки з JWT" "JSON/HTTPS"
        web -> monCtl "Запити моніторингу з JWT" "JSON/HTTPS"
        sendgrid -> hook "Повідомляє статус доставки (webhook)" "JSON/HTTPS"

        # всередині API
        authCtl -> repos "Читає користувача й роль"
        valCtl -> valMgr "Викликає оцінити()"
        monCtl -> monMgr "Викликає"
        hook -> monMgr "Оновлює статус доставки"
        valMgr -> analogs "Викликає підібрати()"
        valMgr -> predict "Викликає розрахуватиFmp(), прогнозуватиСценарії()"
        valMgr -> repos "Зберігає оцінку"
        valMgr -> vinAdapter "Викликає отриматиІсторію(vin)"
        analogs -> repos "Читає активні оголошення"
        predict -> repos "Читає активні моделі"
        monMgr -> repos "Читає й зберігає налаштування, сповіщення"

        # API -> інші контейнери та системи
        repos -> db "Читає й записує дані" "SQL/TCP"
        repos -> files "Завантажує файли моделей" "файловий доступ"
        vinAdapter -> vin "Запитує історію авто (тайм-аут 1,5 с)" "JSON/HTTPS"

        # фоновий обробник
        worker -> db "Записує оголошення Gold, моделі, журнали; створює сповіщення" "SQL/TCP"
        worker -> files "Пише сирі дані й моделі" "файловий доступ"
        worker -> market "Завантажує оголошення в межах лімітів" "JSON/HTTPS"
        worker -> kaggle "Завантажує датасети" "HTTPS"
        worker -> sendgrid "Надсилає email" "JSON/HTTPS"

        production = deploymentEnvironment "Production" {
            deploymentNode "Комп'ютер користувача" "" "Windows / macOS" {
                deploymentNode "Веб-браузер" "" "Chrome, Firefox, Edge" {
                    webInst = containerInstance web
                }
            }
            deploymentNode "Сервер застосунку" "" "Віртуальний сервер, Ubuntu Server 24.04 LTS" {
                deploymentNode "Docker Engine" "" "Docker 27, Docker Compose" {
                    proxy = infrastructureNode "Зворотний проксі" "TLS, роздача SPA, проксі до API" "nginx 1.26"
                    deploymentNode "Контейнер api" "" "python:3.12-slim, Gunicorn + Uvicorn, 4 процеси" {
                        apiInst = containerInstance api
                    }
                    deploymentNode "Контейнер worker" "" "python:3.12-slim" {
                        workerInst = containerInstance worker
                    }
                    deploymentNode "Том /data" "" "Docker volume" {
                        filesInst = containerInstance files
                    }
                }
            }
            deploymentNode "Сервер бази даних" "" "Віртуальний сервер, Ubuntu Server 24.04 LTS" {
                deploymentNode "MySQL Server" "" "MySQL 8.4 LTS" {
                    dbInst = containerInstance db
                }
            }
            webInst -> proxy "Завантажує SPA, викликає API" "HTTPS, порт 443"
            proxy -> apiInst "Проксіює запити" "HTTP, порт 8000"
        }
    }

    views {
        systemContext autovalue "Context" "Діаграма системного контексту ІС AutoValue" {
            include *
            autoLayout tb
        }

        container autovalue "Containers" "Діаграма контейнерів ІС AutoValue" {
            include *
            autoLayout tb
        }

        component api "Components" "Діаграма компонентів контейнера API-застосунок AutoValue" {
            include *
            autoLayout tb
        }

        dynamic autovalue "UC02" "Динамічна діаграма UC-02 «Оцінити вартість і ліквідність авто»" {
            seller -> web "Вводить параметри авто, VIN і горизонт продажу"
            web -> api "Надсилає запит на оцінку з JWT"
            api -> db "Перевіряє роль, читає активні моделі FMP і SVS"
            api -> files "Завантажує файли активних моделей"
            api -> vin "Запитує історію за VIN (паралельно з кроком 6; тайм-аут 1,5 с)"
            api -> db "Читає активні оголошення для аналогів"
            api -> db "Зберігає оцінку, сценарії й аналоги"
            autoLayout lr
        }

        deployment autovalue production "Production" "Діаграма розгортання, середовище Production" {
            include *
            autoLayout lr
        }

        styles {
            element "Element" {
                color #ffffff
            }
            element "Person" {
                shape Person
                background #08427b
            }
            element "Software System" {
                background #438dd5
            }
            element "External" {
                background #8b8b8b
            }
            element "Container" {
                background #438dd5
            }
            element "Browser" {
                shape WebBrowser
            }
            element "Database" {
                shape Cylinder
            }
            element "Folder" {
                shape Folder
            }
            element "Component" {
                background #b7d6f4
                color #000000
            }
            element "Infrastructure Node" {
                background #e5e5e5
                color #000000
            }
            relationship "Relationship" {
                dashed true
            }
        }
    }
}
