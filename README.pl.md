# RGL Window Manager

![RGL Open Source project banner](docs/banner.svg)

[English](README.md) · [Licencja](LICENSE)

## Opis

Narzędzie zmienia zachowanie czerwonego i zielonego przycisku macOS. Zamknięcie ostatniego standardowego okna wysyła żądanie normalnego zakończenia aplikacji, zielony przycisk maksymalizuje okno i przywraca jego rozmiar. Nie wymusza zamknięcia ani nie omija dialogów zapisu.

![Schemat zamykania ostatniego okna](docs/window-behavior.svg)

## Wymagania

Apple Silicon; docelowo macOS 14+. Testowano na M4 z macOS 27.2.1. Inne wersje nie są jeszcze zweryfikowane. Kompilacja wymaga Xcode lub Command Line Tools.

Nadaj uprawnienie Dostępność w Ustawieniach systemowych > Prywatność i ochrona. Jeżeli potrzeba, sprawdź Monitorowanie wprowadzania. Menu na pasku pozwala wstrzymać lub zakończyć aplikację. Najpierw przetestuj na pustym dokumencie TextEdit. Nie wszystkie aplikacje obsługują standardowe kontrolki.

## Instalacja

**[Pobierz aplikację ARM64 (ZIP)](downloads/RGL-Window-Manager-1.0.0-arm64.zip)** · [SHA-256](downloads/SHA256SUMS.txt)

Pobierz powyższy ZIP, rozpakuj i przenieś aplikację do ~/Applications. Wydanie podpisane jest lokalnie, bez notaryzacji Apple. W razie ostrzeżenia zweryfikuj źródło i użyj standardowych ustawień systemowych. Nie wyłączaj zabezpieczeń.

Po pobraniu archiwum źródłowego rozpakuj je i przejdź w Terminalu do katalogu projektu. Pomiń wtedy klonowanie.

    git clone https://github.com/tyrielmm-bot/-RGL-Window-Manager.git
    cd ./-RGL-Window-Manager
    # Brak dodatkowych zależności
    ./build.sh
    ./install.sh

Opcjonalny start przy logowaniu: ./install.sh --login przy pierwszej instalacji. Aby usunąć, zakończ aplikację i uruchom ./uninstall.sh. Istniejące aplikacje nie są nadpisywane.

Brak telemetrii chmurowej, reklam i przesyłania danych.

RGL to niezależny projekt technologiczny Michała Maruszy, poświęcony retro gamingowi, klasycznym komputerom, współczesnemu sprzętowi, praktycznym narzędziom macOS i inżynierii wspieranej przez AI.

[YouTube](https://www.youtube.com/channel/UCF1jxJh6JCfRQazdSQlh79g) · [TikTok](https://www.tiktok.com/@retrogaminglab) · [Instagram](https://www.instagram.com/retrogaminglaptop/) · [Facebook](https://facebook.com/104422655099409) · [Threads](https://www.threads.net/@retrogaminglaptop) · [X](https://x.com/LaptopRetro) · [Patronite](https://patronite.pl/retrogaminglab)
