<div align="center">

# Lumen

**Графическая оболочка для Linux на Quickshell**

Форк [Caelestia](https://github.com/caelestia-dots/shell), переработанный в самостоятельную оболочку

</div>

---

## Что это

Lumen — это оболочка для Hyprland, целиком построенная на кодовой базе Caelestia. Она сохраняет внешний вид, анимации, шрифты и иконки оригинала, но развивается как отдельный проект со своими возможностями.

В отличие от оригинала, Lumen открыта для расширения: своя система плагинов, виджеты на рабочем столе, встроенные обновления и установщик, работающий как на Omarchy, так и на чистом Arch.

## Возможности

- Полный перенос Caelestia: бар, дашборд, лаунчер, боковая панель, экран блокировки, уведомления
- Система плагинов: свои вкладки, сервисы и демоны, включаются в настройках
- Виджеты на рабочем столе с редактором раскладки
- Обновления прямо из настроек: проверка версии и пересборка
- Установщик с определением платформы: Omarchy и чистый Arch
- Защита от поломок: изоляция падающих плагинов, безопасный режим, сторож оболочки

## Установка

```bash
git clone https://github.com/velvet-software-ux/lumen-arch
cd lumen-arch
./install/install.sh install
```

## Управление

| Клавиши | Действие |
|---|---|
| `Super + \` | Переключить оболочку Lumen / Omarchy |

## Благодарности

Lumen не был бы возможен без работы этих проектов.

| Проект | Автор | Лицензия | Что взято |
|---|---|---|---|
| [Caelestia](https://github.com/caelestia-dots/shell) | [caelestia-dots](https://github.com/caelestia-dots) | GPL-3.0 | Основа оболочки: интерфейс, анимации, компоненты, демоны |
| [librepods](https://github.com/kavishdevar/librepods) | [Kavish Devar](https://github.com/kavishdevar) | GPL-3.0 | Демон AirPods для плагина |
| [omarchy-pods](https://github.com/thisisgm/omarchy-pods) | [GM](https://github.com/thisisgm) | MIT | Логика панели AirPods |
| [Quickshell](https://github.com/quickshell-mirror/quickshell) | [quickshell-mirror](https://github.com/quickshell-mirror) | MIT | Основа, на которой работает оболочка |

## Лицензия

Lumen распространяется под **GPL-3.0**, как и Caelestia, на основе которой он построен. Полный текст — в файле [LICENSE](LICENSE).

Проект не является официальной сборкой Caelestia и не связан с её авторами.
