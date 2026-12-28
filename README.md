# HDThema

**Português** | [English](README.en.md)

Tema escuro para a IDE do Lazarus, inspirado no visual da IDE do Delphi. O pacote muda as janelas da IDE, as cores do editor de código e a fonte, e permite ligar as ligaduras no editor.

## Recursos

### Tema da IDE

- Temas **Dark** e **Light**, escolhidos em uma página própria nas opções da IDE.
- No Dark, o tema cobre menus, barras de título, bordas, dicas e controles nativos do Windows, com fundo `#2D2F32`. O motor é o [MetaDarkStyle](https://github.com/zamtmn/metadarkstyle), com a paleta do HDThema.
- O tema escolhido fica salvo e é aplicado sempre que a IDE abre.
- Formulários abertos no Form Designer nunca são pintados, então as cores do tema não vão parar no seu projeto.

### Ajustes de legibilidade no tema Dark

- **Links das páginas de opções:** o azul escuro padrão vira `#4D9CB3`.
- **Janela Mensagens:** cabeçalhos em tons escuros, no lugar do amarelo, verde e azul fortes.
- **Inspetor de Objetos:** cores legíveis para valores alterados, referências, subpropriedades, propriedades somente leitura e valores diferentes entre componentes selecionados.
- **Combobox e listas:** borda visível, com realce no mouse e no foco, e item selecionado legível.
- **Dicas em HTML:** fundo escuro no lugar do amarelo, no painel de ajuda do Inspetor de Objetos e nas dicas do editor.

Na janela Mensagens e no Inspetor de Objetos, só mudam as cores que ainda estão no padrão da IDE. As que você personalizou ficam como estão.

### Cores do editor

- Esquema **HDThema_HardDev**, convertido de um tema do Delphi (`HardDev-theme 22.0.reg`).
- Instalado e selecionado automaticamente no tema Dark. No Light, volta o esquema que você usava antes.
- Cores para Object Pascal, formulários (`.lfm`/`.dfm`), XML, HTML, CSS, C/C++, Java, JavaScript, PHP, Python, Perl, Pike, SQL, Shell, batch do Windows, INI, arquivos `.po`, diff, texto puro e janela de Assembler.

### Fonte do editor

- Instala a família **JetBrains Mono** (16 variações) só para o seu usuário do Windows, sem precisar de administrador.
- Usa **JetBrains Mono Light, tamanho 13**, em todos os editores abertos, no Dark e no Light. Você pode escolher outra fonte e outro tamanho, ou desligar a opção e usar a fonte das opções da IDE.
- O zoom do editor (Ctrl + roda do mouse) é respeitado.

### Cursor do editor

- Formato: linha vertical, bloco, meio bloco ou sublinhado. A linha vertical pode ter de 1 a 8 pixels de espessura.

### Minimapa

- Mostra o arquivo em miniatura à direita do editor, com as cores do destaque de sintaxe e o trecho visível marcado. Clique ou arraste para navegar. A largura é ajustável. Vem desligado.
- Mostra também as linhas modificadas, os marcadores e os pontos de parada. Em arquivos que não cabem inteiros, a borda direita mostra essas marcas do arquivo todo.
- Com ele ligado, a faixa de visão geral da IDE, ao lado da barra de rolagem, fica escondida.

### Cores do autocompletar

- No tema Dark, os tipos da lista (`var`, `type`, `function`...) ganham cores legíveis no fundo escuro.

### Fonte dos painéis

- Fonte e tamanho da janela Mensagens e do Inspetor de Objetos, que a IDE não deixa mudar. Vem desligada.

### Ligaduras

- Uma caixa de seleção liga ou desliga as ligaduras, que mostram sequências como `=>`, `<>` e `->` como um símbolo só.
- O plugin se oferece para reconstruir a IDE e reiniciá-la no final.

### Quebra de linha

- Uma caixa de seleção quebra as linhas longas na margem direita do editor, ou na largura da janela se ela for mais estreita.
- A quebra é só visual: o arquivo não muda e a numeração continua a das linhas reais.

### Restaurar padrões

- Um botão desfaz as mudanças do HDThema: tema, esquema de cores, fonte do editor, ligaduras, quebra de linha, minimapa, cursor e fonte dos painéis.

## Requisitos

- Windows 10 1809 ou superior
- Lazarus com FPC 3.2.2 (desenvolvido e testado no Lazarus 4.8)
- Pacote [MetaDarkStyle](https://github.com/zamtmn/metadarkstyle)

## Instalação

1. Baixe o [MetaDarkStyle](https://github.com/zamtmn/metadarkstyle), abra `metadarkstyle.lpk` no Lazarus e compile.
2. **Não instale** o `metadarkstyledsgn.lpk`. Ele também aplica um tema à IDE e entra em conflito com o HDThema. Se já estiver instalado, desinstale antes.
3. Baixe este repositório em uma pasta definitiva. As fontes são lidas da pasta `font` do pacote.
4. No Lazarus, vá em **Pacote → Abrir arquivo de pacote (.lpk)** e abra `hdthema.lpk`.
5. Clique em **Compilar** e depois em **Usar → Instalar**. Confirme a reconstrução da IDE.
6. Depois que a IDE abrir, **reinicie mais uma vez**. O Lazarus só enxerga o novo esquema de cores do editor na abertura seguinte. Isso só é preciso na instalação.

## Como usar

Abra **Ferramentas → Opções → Ambiente → HDTemas**. A página está em português.

| Opção | O que faz | Quando vale |
|---|---|---|
| **Tema** | Alterna entre Dark e Light | Parte na hora, o restante ao reiniciar a IDE |
| **Usar esta fonte no editor** | Escolhe a fonte e o tamanho do editor | Na hora |
| **Cursor** e **Espessura** | Mudam o formato e a espessura do cursor | Na hora |
| **Mostrar o minimapa a direita do editor** | Liga ou desliga o minimapa. **Largura** vai de 60 a 300 pixels | Na hora |
| **Ligaduras no editor** | Liga ou desliga as ligaduras | Depois de reconstruir e reiniciar a IDE |
| **Quebrar linhas na margem direita do editor** | Liga ou desliga a quebra visual de linha | Na hora |
| **Usar esta fonte em Mensagens e no Inspetor de Objetos** | Escolhe a fonte e o tamanho desses painéis | Na hora |
| **Restaurar padroes da IDE** | Desfaz as mudanças do HDThema | Ao reiniciar a IDE. Com ligaduras ligadas, também é preciso reconstruí-la |

### Sobre as ligaduras

No SynEdit, o editor do Lazarus, as ligaduras são definidas na compilação. Por isso, ao mudar essa opção, o HDThema:

1. Adiciona ou remove `-dWINDOWS_LIGATURE` no `synedit.lpk` da sua instalação do Lazarus, com uma cópia do original em `synedit.lpk.hdthema_bak`.
2. Apaga os arquivos compilados do SynEdit, para que ele seja recompilado.
3. Pergunta se pode reconstruir a IDE e, no final, se pode reiniciá-la.

Você precisa ter permissão de escrita na pasta do Lazarus. Se recusar a reconstrução, a mudança vale na próxima vez que a IDE for reconstruída.

## Desinstalação

1. Em **Ferramentas → Opções → Ambiente → HDTemas**, clique em **Restaurar padroes da IDE**. Faça isso **antes** de desinstalar, porque a página some junto com o pacote.
2. Vá em **Pacote → Instalar/Desinstalar pacotes**, remova o `HDThema` e reconstrua a IDE.

Se você mantiver o pacote instalado, o HDThema só volta a aplicar a fonte do editor quando você marcar **Usar esta fonte no editor** de novo. As fontes instaladas no Windows permanecem e podem ser removidas em **Configurações → Personalização → Fontes**.

## Solução de problemas

- **As cores do editor não mudaram:** reinicie a IDE mais uma vez.
- **As ligaduras não mudaram:** confira se a IDE foi reconstruída **depois** de você mudar a opção, e então reiniciada.
- **A fonte não foi instalada:** veja o arquivo `HDThema.log` na pasta de configuração do Lazarus, normalmente `%LOCALAPPDATA%\lazarus`.
- **Suas mudanças no esquema HDThema_HardDev sumiram:** o esquema é gerado de novo pelo plugin. Salve as suas alterações com outro nome.

## Estrutura do projeto

O código segue o padrão MVC:

| Pasta | Conteúdo |
|---|---|
| `src/HDThemaReg.pas` | Registro na IDE e aplicação do tema na abertura |
| `src/Model` | Paletas, opções salvas, esquema do editor, fontes e ligaduras |
| `src/View` | Página de opções, acabamento dos controles, estilo das dicas, fontes, cursor, minimapa, autocompletar e quebra de linha |
| `src/Controller` | Aplicação do tema e reconstrução da IDE |
| `font` | Fontes JetBrains Mono |

## Créditos

- [MetaDarkStyle](https://github.com/zamtmn/metadarkstyle), de Andrey Zubarev e Alexander Koblov: motor do tema escuro, usado como dependência e instalado à parte, sob a licença LGPL 2.1 ou superior, com exceção de link.
- [JetBrains Mono](https://github.com/JetBrains/JetBrainsMono), da JetBrains: fonte do editor, sob a licença SIL Open Font License 1.1.

## Licença

O código do HDThema está sob a [licença MIT](LICENSE). As fontes da pasta `font` têm licença própria, a [SIL Open Font License 1.1](font/OFL.txt). A unit `src/View/HDThemaLineWrap.pas` é adaptada do SynEdit e segue a licença dele: MPL 1.1 ou GPL 2.

As versões antigas de `src/Model/HDThemaOptions.pas`, no histórico do Git, foram adaptadas do MetaDarkStyle e seguem a licença dele. O arquivo foi reescrito depois.
