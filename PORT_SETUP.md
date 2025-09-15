# 🔧 Настройка порта для Perl Shell

Приложение поддерживает несколько способов настройки порта:

## 🚀 Способы запуска на разных портах:

### 1. Переменная окружения PORT
```bash
# Windows
set PORT=8080
perl app.pl daemon

# Linux/macOS  
export PORT=8080
perl app.pl daemon
```

### 2. Готовые скрипты запуска

**Windows:**
- `start_server.bat` - интерактивный выбор порта (по умолчанию 8080)
- `start_port_8080.bat` - запуск на порту 8080
- `start_port_5000.bat` - запуск на порту 5000

**Linux/macOS:**
- `start_server.sh` - интерактивный выбор порта (по умолчанию 8080)

### 3. Прямой запуск с указанием порта
```bash
# Метод 1: через переменную окружения
PORT=9090 perl app.pl daemon

# Метод 2: через аргументы Mojolicious
perl app.pl daemon -l http://*:9090

# Метод 3: для разработки с автоперезагрузкой
perl app.pl daemon -w -l http://*:8080
```

### 4. Примеры запуска на популярных портах:

```bash
# Порт 8080 (часто используется для веб-приложений)
PORT=8080 perl app.pl daemon

# Порт 5000 (Flask/Python стиль)
PORT=5000 perl app.pl daemon

# Порт 9000 (альтернативный веб-порт)
PORT=9000 perl app.pl daemon

# Порт 4000 (Node.js стиль)
PORT=4000 perl app.pl daemon
```

## 📋 Быстрый старт:

### Если порт 3000 занят:

**Windows (самый простой способ):**
```cmd
start_port_8080.bat
```

**Linux/macOS:**
```bash
export PORT=8080 && perl app.pl daemon
```

### Для разработки с автоперезагрузкой:
```bash
PORT=8080 perl app.pl daemon -w
```

## 🔍 Проверка доступных портов:

**Windows:**
```cmd
netstat -an | findstr :8080
```

**Linux/macOS:**
```bash
netstat -tuln | grep :8080
# или
lsof -i :8080
```

## ⚡ Рекомендации:

- **8080** - стандартный альтернативный HTTP порт
- **5000** - популярен для разработки
- **9000** - хорошая альтернатива
- **4000** - часто свободен

Избегайте системных портов (< 1024) без прав администратора!
