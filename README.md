# Biblioteca — MVP Android

Aplicativo Flutter inicial para leitura de PDFs pessoais e descoberta de títulos pelo catálogo Open Library.

## O que já está implementado
- Importação de PDFs pelo seletor de arquivos do Android.
- Cópia do PDF para o armazenamento privado do aplicativo.
- Estante local com título e progresso de leitura.
- Leitor PDF com navegação entre páginas.
- Preferências visuais: claro, sépia e escuro (o tema escuro aplica inversão visual; pode variar conforme o conteúdo do PDF).
- Busca de livros na API pública da Open Library.
- Abertura do registro do livro no site da Open Library para conferir opções legais de leitura/empréstimo.

## Requisitos
- Flutter estável instalado.
- Android Studio + Android SDK.
- JDK compatível com a versão do Android Gradle Plugin instalada pelo Flutter.

## Executar
```bash
flutter pub get
flutter run
```

## Gerar APK de teste
```bash
flutter build apk --debug
```
O APK será gerado em `build/app/outputs/flutter-apk/app-debug.apk`.

## Limitações desta primeira versão
- Ainda não há contas, sincronização em nuvem, backup remoto ou painel administrativo.
- O progresso é salvo localmente no dispositivo.
- O catálogo é consultado online e não garante que todo título tenha PDF gratuito.
- Marcadores, destaques, notas, áudio e IA ainda não estão implementados.
- A busca Open Library precisa de internet.

## Próximas etapas recomendadas
1. Testar importação e leitura em diferentes aparelhos Android.
2. Implementar marcadores, destaques e anotações.
3. Criar backend seguro para contas, sincronização e backup.
4. Criar catálogo próprio com metadados, licenças, links e curadoria.
5. Preparar política de privacidade, termos e requisitos da Google Play.
