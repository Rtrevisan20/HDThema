# HDThema

[Português](README.md) | **English**

A dark theme for the Lazarus IDE, inspired by the look of the Delphi IDE. The package changes the IDE windows, the code editor colors and the font, and lets you turn on ligatures in the editor.

## Features

### IDE theme

- **Dark** and **Light** themes, chosen on a dedicated page in the IDE options.
- In Dark, the theme covers menus, title bars, borders, hints and native Windows controls, with a `#2D2F32` background. The engine is [MetaDarkStyle](https://github.com/zamtmn/metadarkstyle), using the HDThema palette.
- Your choice is saved and applied every time the IDE starts.
- Forms open in the Form Designer are never painted, so theme colors don't end up in your project.

### Readability fixes in the Dark theme

- **Links on the options pages:** the default dark blue becomes `#4D9CB3`.
- **Messages window:** dark-toned headers instead of the bright yellow, green and blue.
- **Object Inspector:** readable colors for changed values, references, subproperties, read-only properties and values that differ between selected components.
- **Combo boxes and lists:** a visible border, highlighted on hover and focus, and a readable selected item.
- **HTML hints:** a dark background instead of yellow, in the Object Inspector help panel and in editor hints.

In the Messages window and the Object Inspector, only colors still set to the IDE default are changed. Colors you customized stay as they are.

### Editor colors

- The **HDThema_HardDev** scheme, converted from a Delphi theme (`HardDev-theme 22.0.reg`).
- Installed and selected automatically in the Dark theme. In Light, the scheme you used before comes back.
- Colors for Object Pascal, forms (`.lfm`/`.dfm`), XML, HTML, CSS, C/C++, Java, JavaScript, PHP, Python, Perl, Pike, SQL, Shell, Windows batch, INI, `.po` files, diff, plain text and the Assembler window.

### Editor font

- Installs the **JetBrains Mono** family (16 styles) for your Windows user only, with no administrator rights needed.
- Uses **JetBrains Mono Light, size 13**, in every open editor, in both Dark and Light. You can choose another font and size, or turn the option off to use the font from the IDE options.
- Editor zoom (Ctrl + mouse wheel) is respected.

### Editor caret

- Shape: vertical line, block, half block or underline. The vertical line can be 1 to 8 pixels wide.

### Minimap

- Shows a miniature of the file to the right of the editor, with syntax colors and the visible part marked. Click or drag to navigate. The width is adjustable. Off by default.
- It also shows modified lines, bookmarks and breakpoints. When the file does not fit, the right edge shows those marks for the whole file.
- While it is on, the IDE's overview strip next to the scroll bar is hidden.

### Code completion colors

- In the Dark theme, the types in the list (`var`, `type`, `function`...) get colors that are readable on a dark background.

### Panel font

- Font and size for the Messages window and the Object Inspector, which the IDE does not let you change. Off by default.

### Ligatures

- A checkbox turns ligatures on or off. They show sequences such as `=>`, `<>` and `->` as a single symbol.
- The plugin offers to rebuild the IDE and to restart it when the build finishes.

### Line wrap

- A checkbox wraps long lines at the editor's right margin, or at the window width if that is narrower.
- The wrap is only visual: the file does not change and line numbers still refer to the real lines.

### Restore defaults

- One button undoes the HDThema changes: theme, color scheme, editor font, ligatures, line wrap, minimap, caret and panel font.

## Requirements

- Windows 10 1809 or later
- Lazarus with FPC 3.2.2 (developed and tested on Lazarus 4.8)
- The [MetaDarkStyle](https://github.com/zamtmn/metadarkstyle) package

## Installation

1. Download [MetaDarkStyle](https://github.com/zamtmn/metadarkstyle), open `metadarkstyle.lpk` in Lazarus and compile it.
2. **Do not install** `metadarkstyledsgn.lpk`. It also applies a theme to the IDE and conflicts with HDThema. If it is already installed, uninstall it first.
3. Download this repository to a permanent folder. The fonts are read from the package's `font` folder.
4. In Lazarus, go to **Package → Open Package File (.lpk)** and open `hdthema.lpk`.
5. Click **Compile**, then **Use → Install**. Confirm the IDE rebuild.
6. Once the IDE opens, **restart it one more time**. Lazarus only picks up the new editor color scheme on the following start. This is only needed when installing.

## Usage

Open **Tools → Options → Environment → HDTemas**. The page itself is in Portuguese.

| Option | What it does | When it takes effect |
|---|---|---|
| **Tema** (Theme) | Switches between Dark and Light | Partly right away, the rest after restarting the IDE |
| **Usar esta fonte no editor** (Use this font in the editor) | Sets the editor font and size | Right away |
| **Cursor** and **Espessura** (Caret and width) | Change the caret shape and width | Right away |
| **Mostrar o minimapa a direita do editor** (Show the minimap to the right of the editor) | Turns the minimap on or off. **Largura** (Width) goes from 60 to 300 pixels | Right away |
| **Ligaduras no editor** (Editor ligatures) | Turns ligatures on or off | After rebuilding and restarting the IDE |
| **Quebrar linhas na margem direita do editor** (Wrap lines at the right margin) | Turns visual line wrap on or off | Right away |
| **Usar esta fonte em Mensagens e no Inspetor de Objetos** (Use this font in Messages and the Object Inspector) | Sets the font and size of those panels | Right away |
| **Restaurar padroes da IDE** (Restore IDE defaults) | Undoes the HDThema changes | After restarting the IDE. If ligatures are on, it must also be rebuilt |

### About ligatures

In SynEdit, the Lazarus editor, ligatures are set at compile time. So when you change this option, HDThema:

1. Adds or removes `-dWINDOWS_LIGATURE` in the `synedit.lpk` of your Lazarus installation, keeping a copy of the original in `synedit.lpk.hdthema_bak`.
2. Deletes the compiled SynEdit files so that it gets recompiled.
3. Asks whether it can rebuild the IDE and, at the end, whether it can restart it.

You need write access to the Lazarus folder. If you decline the rebuild, the change takes effect the next time the IDE is rebuilt.

## Uninstalling

1. In **Tools → Options → Environment → HDTemas**, click **Restaurar padroes da IDE**. Do this **before** uninstalling, because the page goes away with the package.
2. Go to **Package → Install/Uninstall Packages**, remove `HDThema` and rebuild the IDE.

If you keep the package installed, HDThema only applies the editor font again once you check **Usar esta fonte no editor**. The fonts installed in Windows remain and can be removed in **Settings → Personalization → Fonts**.

## Troubleshooting

- **The editor colors did not change:** restart the IDE one more time.
- **The ligatures did not change:** check that the IDE was rebuilt **after** you changed the option, and then restarted.
- **The font was not installed:** see the `HDThema.log` file in the Lazarus configuration folder, usually `%LOCALAPPDATA%\lazarus`.
- **Your changes to the HDThema_HardDev scheme disappeared:** the plugin regenerates the scheme. Save your changes under another name.

## Project structure

The code follows the MVC pattern:

| Path | Contents |
|---|---|
| `src/HDThemaReg.pas` | IDE registration and applying the theme at startup |
| `src/Model` | Palettes, saved options, editor scheme, fonts and ligatures |
| `src/View` | Options page, control finishing, hint style, fonts, caret, minimap, code completion and line wrap |
| `src/Controller` | Applying the theme and rebuilding the IDE |
| `font` | JetBrains Mono fonts |

## Credits

- [MetaDarkStyle](https://github.com/zamtmn/metadarkstyle), by Andrey Zubarev and Alexander Koblov: dark theme engine, used as a dependency and installed separately, under the LGPL 2.1 or later, with a linking exception.
- [JetBrains Mono](https://github.com/JetBrains/JetBrainsMono), by JetBrains: editor font, under the SIL Open Font License 1.1.

## License

The HDThema code is under the [MIT license](LICENSE). The fonts in the `font` folder have their own license, the [SIL Open Font License 1.1](font/OFL.txt). The `src/View/HDThemaLineWrap.pas` unit is adapted from SynEdit and keeps its license: MPL 1.1 or GPL 2.

Older versions of `src/Model/HDThemaOptions.pas`, in the Git history, were adapted from MetaDarkStyle and remain under its license. The file has since been rewritten.
