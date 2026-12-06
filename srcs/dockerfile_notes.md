--no-install-recommends: MariaDB için zorunlu olmayan, sadece "tavsiye edilen" ekstra paketleri kurmaz; imajı temiz ve hafif tutar.

rm -rf /var/lib/apt/lists/*: Kurulum bittikten sonra apt-get update ile indirilen geçici paket listelerini silerek gereksiz yer kaplamasını engeller.


Klasör	İçinde ne var
/etc	Ayar dosyaları. Her programın ayarları burada bir alt klasörde durur.
/usr/bin	Sistemin kendi programları (ls, cat, bash). Paket yöneticisi (apt) yönetir.
/usr/local/bin	Senin elle eklediğin programlar ve script'ler. apt buraya dokunmaz.
/var/lib	Programların kalıcı verileri. MariaDB'nin veritabanı dosyaları /var/lib/mysql içinde.
/run	Programlar çalışırken oluşturduğu geçici dosyalar.




1. #!/bin/bash — # Yorum Satırı Değil mi, Nasıl Anladı?
Evet, # işareti Bash için yorum satırıdır. Ama dosyanın en ilk iki karakteri #! olduğunda buna Shebang denir ve bunu okuyan şey Bash değil, doğrudan Linux Çekirdeği (Kernel) olur.

Sen dosyayı çalıştırdığında Linux çekirdeği dosyanın ilk iki baytına bakar.

#! karakterlerini görünce "Bu bir metin scripti, bunu doğrudan ben çalıştıramam; yanında yazan /bin/bash programını açıp bu dosyayı ona vereyim" der.

Ardından /bin/bash açılır, dosyayı okumaya başlar. İlk satırda # gördüğü için onu normal bir yorum satırı sayıp atlar ve 2. satırdan itibaren komutları çalıştırır.