const fs = require('fs');

let gd = fs.readFileSync('main.gd', 'utf8');

// Update paths to the new vertical stack structure
gd = gd.replace(/TextureSheet" \+ anim\)/g, "PanelSprites/PanelSheet/TextureSheet\" + anim)");
gd = gd.replace(/HighlightRect" \+ anim\)/g, "PanelSprites/PanelSheet/TextureSheet\" + anim + \"/HighlightRect\" + anim)");
gd = gd.replace(/AnimFrame" \+ anim\)/g, "PanelSprites/PanelAnim/AnimFrame\" + anim)");

fs.writeFileSync('main.gd', gd);
