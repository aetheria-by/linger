**Предупреждение:** в той версии Aetheria есть известные ошибки в коде, поэтому рекомендуется устанавливать Aetheria начиная с версии 13.8.200.

### Linger

<p align="center"><a href="README.md"><img alt="🇧🇷 Português" src="https://img.shields.io/badge/%F0%9F%87%A7%F0%9F%87%B7_Portugu%C3%AAs-009739?style=for-the-badge"></a> <a href="README.it.md"><img alt="🇮🇹 Italiano" src="https://img.shields.io/badge/%F0%9F%87%AE%F0%9F%87%B9_Italiano-CE2B37?style=for-the-badge"></a> <a href="README.ru.md"><img alt="🇷🇺 Русский" src="https://img.shields.io/badge/%F0%9F%87%B7%F0%9F%87%BA_%D0%A0%D1%83%D1%81%D1%81%D0%BA%D0%B8%D0%B9-0039A6?style=for-the-badge"></a> <a href="README.sco.md"><img alt="🏴󠁧󠁢󠁳󠁣󠁴󠁿 Scots" src="https://img.shields.io/badge/Scots-0065BF?style=for-the-badge&logo=data%3Aimage%2Fsvg%2Bxml%3Bbase64%2CPHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCA2MCAzNiI%2BPHJlY3Qgd2lkdGg9IjYwIiBoZWlnaHQ9IjM2IiBmaWxsPSIjMDA2NUJGIi8%2BPHBhdGggZD0iTTAgMCBMNjAgMzYgTTYwIDAgTDAgMzYiIHN0cm9rZT0iI2ZmZiIgc3Ryb2tlLXdpZHRoPSI3Ii8%2BPC9zdmc%2B"></a> <a href="README.en.md"><img alt="🇬🇧 English" src="https://img.shields.io/badge/%F0%9F%87%AC%F0%9F%87%A7_English-012169?style=for-the-badge"></a> <a href="README.ca.md"><img alt="🇪🇸 Català" src="https://img.shields.io/badge/%F0%9F%87%AA%F0%9F%87%B8_Catal%C3%A0-C60B1E?style=for-the-badge"></a></p>

**Версия:** r15

- Приложения остаются живыми в оперативной памяти после открытия
- Миграция простаивающего в ZRAM под давлением
- ZRAM принудительно установлена на 3 ГБ
- Схема «пять на три»
- Freezer кэшированных приложений отключён
- Лимит фоновых процессов убран
- Phantom Process Killer отключён, потолок поднят
- Корзины ожидания переведены в активное состояние
- Исключение в Doze для основных приложений
- Адаптивная батарея отключена
- Ожидание приложений отключено
- Оптимизация батареи нейтрализована
- Ограничитель памяти нейтрализован
- Защита в очереди завершения
- Компактизация кэшированных приложений включена
- Максимальное время пустого процесса увеличено
- Блокировка повторной синхронизации Google Play Services
- Снижено давление кэша файлов
- Защита рабочего набора в MGLRU
- Пул заранее созданных процессов включён
- Сборщик мусора, возвращающий память без завершения процессов
- Кэш адреса пробуждения каждого приложения
- Прямой планировщик хранилища
- Упреждающее чтение на 128
- Увеличенная очередь хранилища
- Разнесённая фоновая запись
- Нижняя граница плавности — 60 Гц
- Без падения до 30 Гц и ниже
- Подмена частоты обновления для приложений отключена
- Укороченный путь кадра
- Без ожидания сигнала и обратного давления
- Три буфера кадра
- Масштабы анимации не тронуты
- Журнал в linger.log
- Удаление, восстанавливающее систему

После установки и перезагрузки подождите пять минут, пока система адаптируется, прежде чем судить о плавности.
