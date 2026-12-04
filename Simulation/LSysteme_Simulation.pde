// L-System Simulation (Processing 4, Java-Modus)
// Lea Vianne Eichler, Dana Lenzig und Luise Schäffel für das Modul Beleuchtung und Rendering 
//
// Einfache Formel zum Lernen wie L-Systeme funktionieren: F -> F[+F]F[-F]F
// Vier Beispiel-Pflanzen mit unterschiedlich komplexen Formeln:
//   Laubbaum : 1 lange Regel                          Tanne : 2 Regeln (X und F)
//   Gras     : 2 Regeln, lange Triebregel             Zufallsbaum : 3 Regeln für F, zufällig gewählt (stochastisch)
// Oben rechts im Textfeld stehen immer die Regeln der gewählten Pflanze.
//
// Bedienung:
//   Regler links         : Iterationen, Winkel, Zufall
//   STAMM / BLÄTTER      : Schalter ein/aus
//   Pflanzen-Buttons     : setzen Regeln und passende Standardwerte
//   Play / Leertaste     : aktuelle Iteration Symbol für Symbol aufbauen, orange Markierung läuft die Formel entlang und zeigt das aktuelle Symbol
//   Pause + Pfeiltasten  : links/rechts = ein Symbol zurück/vor
//   Zeitleiste           : unter den Buttons anklicken/ziehen, um innerhalb der aktuellen Iteration zu springen
//   Formel               : Symbol anklicken = dorthin springen
//   Zurücksetzen         : Standardwerte der gewählten Pflanze/Formel
//   Esc                  : Programm beenden (die Simulation läuft im Vollbild)
//
// Farbpalette: Stamm 7f4f24 | Blätter 4f772d | Boden 90a955 | Leiste b6ad90 | Text 582f0e | Himmel blau

// ---------- Schriften (die erste installierte Schrift der Liste wird verwendet) ----------
String[] sansFonts = { "Roboto", "Segoe UI", "Helvetica Neue", "Arial", "Noto Sans", "DejaVu Sans" };
String[] monoFonts = { "Roboto", "Consolas", "Menlo", "DejaVu Sans Mono", "Liberation Mono", "Courier New" };
String[] installed;
PFont sans, sansB, mono;

// ---------- Farben ----------
color cStem = #7F4F24, cLeaf = #4F772D, cLeafDark = #3E6423, cLeafLight = #648E3C;
color cGround = #90A955, cPanel = #B6AD90, cText = #582F0E, cInk = #341A06;   // cInk: dunkleres Braun für Schrift und Regler
color cSkyTop = #7ABDE8, cSkyBottom = #CEE8F7, cCream = #F5EEDC;
color[] petal = { #F5EDD6, #E9BA57, #CC644A, #DE96A0 };

// ---------- Pflanzen ----------
// Index 0 ist die einfache Formel, 1 bis 4 die Pflanzen.
// Regeln je Pflanze: { Symbol, Ersetzung, Wahrscheinlichkeit in % }. Hat ein Symbol mehrere Regeln,
// wird bei jeder Ersetzung eine davon zufällig gewählt (stochastisches L-System).
String[] formName = { "Einfache Formel", "Laubbaum", "Tanne", "Gras", "Zufallsbaum" };
String[] formAxiom = { "F", "F", "X", "X", "F" };
String[][][] formRules = {
  { { "F", "F[+F]F[-F]F", "100" } },
  { { "F", "FF+[+F-F-F]-[-F+F+F]", "100" } },
  { { "X", "F[+X][-X]FX", "100" }, { "F", "FF", "100" } },
  { { "X", "F+[[X]-X]-F[-FX]+X", "100" }, { "F", "FF", "100" } },
  { { "F", "FF+[+F-F-F]-[-F+F+F]", "40" }, { "F", "F[+F]F[-F]F", "30" }, { "F", "FF-[-F+F]+[+F-F]", "30" } }
};
float[] formAngle = { 25.7, 22.5, 45, 12, 22.5 };
int[] formIter = { 4, 3, 6, 6, 3 };
int[] formMaxIter = { 5, 5, 7, 6, 5 };                // größte einstellbare Iteration
float[] formJit = { 0, 0, 0, 0, 5 };                  // Zufall (Winkelabweichung in Grad)
float[] formDecay = { 1.0, 0.85, 1.0, 1.0, 0.85 };    // Astverkürzung pro Verzweigungsebene
float[] formStem = { 8, 12, 12, 3, 12 };              // Stammbreite in Pixeln
boolean[] formLeaves = { true, true, true, false, true };
int formIdx = 0;                                      // gewählte Pflanze
int genSeed = 11;                                     // Zufallsfolge der stochastischen Regeln
String sentence = "";
int sentenceIter = -1;

// ---------- Aussehen ----------
float branchFactor = 0.8;        // Seitenäste starten 20 % dünner als der Mutterast
float easeAfterBranch = 0.2;     // wie schnell sich der Stamm nach einer Verzweigung verdünnt (kleiner = langsamer)
float thinning = 0.5;            // Verjüngung des Stamms: 0 = keine, 1 = stark
float stemWidth = 12;            // Stammbreite am Boden in Pixeln (je Pflanze)
float leafW = 8, leafL = 20;     // Blattgröße in Pixeln
float segFactor = 0.9;           // Segmentlänge: 1.0 = Baum füllt die Fläche
boolean leavesOn = true, stemOn = true;   // Schalter: Blätter, Stamm (an = dick und spitz zulaufend, aus = dünne Linien)

// ---------- Animation ----------
float animSlow = 0.8;            // Tempo-Faktor: größer = langsamerer Aufbau
boolean animActive = false;      // läuft oder pausiert gerade eine Animation?
boolean playing = false;         // läuft sie (nicht pausiert)?
float pos = 0;                   // Position in Symbolen innerhalb der aktuellen Iteration
int lastMs = 0, viewIter = 3, builtIter = -1;
boolean draggingTL = false, draggingScroll = false;   // Zeitleiste bzw. Scrollleiste wird gezogen

Plant plant;
Plant refPlant;                  // gleicher Baum ohne Zufall (bestimmt Position und Größe)
float fsc, fox, foy;             // Skalierung/Verschiebung der Pflanze (siehe fit)

// ---------- Layout ----------
float ui = 1;                    // Skalierung der Oberfläche (Bildschirmhöhe / 760)
float W, H;                      // Größe der Zeichenfläche in Layout-Koordinaten (Pixel / ui)
float panelW = 300, groundY, baseY;   // Breite der Leiste, Oberkante der Wiese, Fußpunkt der Pflanze

// Textfeld mit Formel (Geometrie wird in drawFormula gesetzt und für die Maus verwendet)
float fBx, fBy, fBw, fBh, fCw, fLineH = 21, fTop = 104;
int fPerLine, fLines = 3, maxScroll = 0, scrollLine = 0, lastCurLine = -1;
float sbX, upY, dnY, trY0, trY1, thumbH;

// Bedienfeld (alles fest)
float btnW = 118, btnH = 36, resetX = 28, playX = 154;
float stemHdrY = 266, leafHdrY = 308;                    // Schalter "STAMM" und "BLÄTTER"
float togX = 228, togW = 44, togH = 22;
float simpleY = 322, simpleH = 32, plantHdrY = 386;      // einfache Formel, Überschrift "PFLANZEN"
float gridY0 = 398, gridW = 118, gridH = 42, gridGapX = 8, gridGapY = 6;   // 2x2-Raster der Pflanzen
float tlX = 28, tlW = 244;                               // Zeitleiste

final int S_ITER = 0, S_ANGLE = 1, S_JIT = 2;            // Regler
Slider[] sliders;
float[] lastTree = new float[3];                         // Reglerwerte beim letzten Neuaufbau
float[][] flowers;

// Fenster- und Darstellungseinstellungen (müssen in settings() stehen)
void settings() {
  fullScreen();                        // Vollbild (beenden mit Esc)
  smooth(8);                           // stärkere Kantenglättung (Anti-Aliasing)
  pixelDensity(displayDensity());      // volle Auflösung auf hochauflösenden Bildschirmen
}

void setup() {
  ui = height / 760.0;                 // alles wird mit dieser Skalierung gezeichnet
  W = width / ui;
  H = height / ui;
  groundY = H - 80;
  baseY = groundY + 16;

  installed = PFont.list();
  sans = pickFont(sansFonts, false, "SansSerif");
  sansB = pickFont(sansFonts, true, "SansSerif.bold");
  mono = pickFont(monoFonts, false, "Monospaced");

  sliders = new Slider[] {
    new Slider("Iterationen", 126, 1, 5, 3, 0, ""),
    new Slider("Winkel", 170, 5, 60, 22.5, 1, "°"),
    new Slider("Zufall", 214, 0, 20, 0, 1, "°")
  };
  applyForm(0);                        // Standardwerte der einfachen Formel
  makeFlowers();
  viewIter = int(sliders[S_ITER].value);
  rebuild();
  noLoop();
}

PFont pickFont(String[] wanted, boolean bold, String fallback) {
  for (String fam : wanted) {
    for (String f : installed) {
      if (f.equals(bold ? fam + " Bold" : fam)) return createFont(f, 14);
    }
  }
  return createFont(fallback, 14);
}

// ---------- L-System ----------

// Ersetzung (Rewriting): alle Symbole werden pro Iteration gleichzeitig ersetzt (feste Zufallsfolge, reproduzierbar)
String generate(int n) {
  randomSeed(genSeed);
  String s = formAxiom[formIdx];
  for (int i = 0; i < n; i++) {
    StringBuilder next = new StringBuilder();
    for (char c : s.toCharArray()) next.append(pickRule(c));
    s = next.toString();
  }
  return s;
}

// Ersetzung für Symbol c; Symbole ohne Regel bleiben unverändert, bei mehreren Regeln entscheidet der Zufall
String pickRule(char c) {
  ArrayList<String[]> rs = new ArrayList<String[]>();
  for (String[] r : formRules[formIdx]) {
    if (r[0].charAt(0) == c) rs.add(r);
  }
  if (rs.isEmpty()) return str(c);
  if (rs.size() == 1) return rs.get(0)[1];
  float x = random(100), acc = 0;
  for (String[] r : rs) {
    acc += float(r[2]);
    if (x < acc) return r[1];
  }
  return rs.get(rs.size() - 1)[1];
}

// Alle Regeln der gewählten Pflanze als Zeilen (bei mehreren Regeln für ein Symbol mit Wahrscheinlichkeit)
String[] ruleLines() {
  String[][] rs = formRules[formIdx];
  String[] out = new String[rs.length];
  for (int i = 0; i < rs.length; i++) {
    int same = 0;
    for (String[] q : rs) {
      if (q[0].equals(rs[i][0])) same++;
    }
    out[i] = (same > 1 ? rs[i][2] + " %  " : "") + rs[i][0] + " → " + rs[i][1];
  }
  return out;
}

// Pflanze wählen: Regeln und passende Standardwerte (Iteration, Winkel, Zufall, Blätter, Stamm)
void applyForm(int i) {
  formIdx = i;
  sliders[S_ITER].maxV = formMaxIter[i];
  sliders[S_ITER].value = sliders[S_ITER].def = formIter[i];
  sliders[S_ANGLE].value = sliders[S_ANGLE].def = formAngle[i];
  sliders[S_JIT].value = sliders[S_JIT].def = formJit[i];
  leavesOn = formLeaves[i];
  stemOn = true;
  sentenceIter = builtIter = -1;               // Strings neu erzeugen, Neuaufbau erzwingen
  scrollLine = 0;
  if (animActive) stopAnimation();
}

// Interpretation (Turtle-Grafik): String -> Liniensegmente (Einheitslänge 1) und Blätter.
// Zusätzlich wird pro Symbol gespeichert, wie viele Segmente/Blätter schon existieren
// und wo die Turtle steht (für die schrittweise Animation).
class Plant {
  String s;
  ArrayList<float[]> segs = new ArrayList<float[]>();     // x1, y1, x2, y2, Dicke Anfang, Dicke Ende
  ArrayList<float[]> leaves = new ArrayList<float[]>();   // x, y, Richtung
  int[] segAt, leafAt;                                    // Anzahl Segmente/Blätter nach Symbol i
  float[] px, py;                                         // Turtle-Position nach Symbol i
  float minX = 0, maxX = 0, minY = 0, maxY = 0;

  // taperTip:  Dicke am Ende des längsten Wegs relativ zum Start (kontinuierliche Verjüngung)
  // branchTip: Dicke des Stamms nach allen Verzweigungen des längsten Wegs
  Plant(String str, float angleDeg, float jit, float decay, float taperTip, float branchTip) {
    s = str;
    int len = s.length();
    segAt = new int[len];
    leafAt = new int[len];
    px = new float[len];
    py = new float[len];

    // 1. Durchlauf: längster Weg (Anzahl F) und meiste Verzweigungen entlang eines Wegs
    ArrayList<Integer> cstC = new ArrayList<Integer>(), cstB = new ArrayList<Integer>();
    int cnt = 0, bc = 0, maxPath = 1, maxBr = 1;
    for (int i = 0; i < len; i++) {
      char c = s.charAt(i);
      if (c == 'F') {
        maxPath = max(maxPath, ++cnt);
      } else if (c == '[') {
        cstC.add(cnt);
        cstB.add(bc);
      } else if (c == ']') {
        cnt = cstC.remove(cstC.size() - 1);
        bc = cstB.remove(cstB.size() - 1) + 1;        // der Stamm hat einen Ast abgegeben
        maxBr = max(maxBr, bc);
      }
    }
    float factor = pow(taperTip, 1.0 / maxPath);          // Dickenfaktor pro Segment
    float branchRatio = pow(branchTip, 1.0 / maxBr);      // Dickenfaktor pro Verzweigung

    // 2. Durchlauf: eigentliche Turtle
    randomSeed(7);                       // gleicher Zufall bei jedem Neuaufbau
    float x = 0, y = 0, h = 0, w = 1, a = radians(angleDeg);
    float pending = 1;                   // noch ausstehende Verdünnung nach Verzweigungen
    int depth = 0;
    ArrayList<float[]> st = new ArrayList<float[]>();
    for (int i = 0; i < len; i++) {
      char c = s.charAt(i);
      if (c == 'F') {
        float l = pow(decay, depth);     // Astverkürzung pro Verzweigungsebene
        float nx = x + sin(h) * l, ny = y - cos(h) * l;
        // Ausstehende Verdünnung wird nicht auf einmal, sondern über mehrere Segmente abgebaut
        float step = pow(pending, easeAfterBranch);
        pending /= step;
        float w2 = w * factor * step;
        segs.add(new float[] { x, y, nx, ny, w, w2 });
        x = nx;
        y = ny;
        w = w2;
        minX = min(minX, x);
        maxX = max(maxX, x);
        minY = min(minY, y);
        maxY = max(maxY, y);
      } else if (c == '+') {
        h -= a + radians(random(-jit, jit));      // links
      } else if (c == '-') {
        h += a + radians(random(-jit, jit));      // rechts
      } else if (c == '[') {
        st.add(new float[] { x, y, h, depth, w, pending * branchRatio });
        depth++;
        w *= branchFactor;               // Seitenast startet dünner
        pending = 1;
      } else if (c == ']') {
        leaves.add(new float[] { x, y, h });      // Blatt am Astende
        float[] q = st.remove(st.size() - 1);
        x = q[0];
        y = q[1];
        h = q[2];
        depth = int(q[3]);
        w = q[4];
        pending = q[5];                  // Stamm wird ab jetzt langsam dünner
      }
      segAt[i] = segs.size();
      leafAt[i] = leaves.size();
      px[i] = x;
      py[i] = y;
    }
    leaves.add(new float[] { x, y, h });
    if (len > 0) leafAt[len - 1] = leaves.size();
  }
}

void rebuild() {
  for (int k = 0; k < sliders.length; k++) lastTree[k] = sliders[k].value;
  if (viewIter != sentenceIter) {                 // String nur bei neuer Iteration erzeugen
    sentence = generate(viewIter);
    sentenceIter = viewIter;
  }
  if (viewIter != builtIter) {                    // neue Iteration: Formel wieder von oben anzeigen
    scrollLine = 0;
    lastCurLine = -1;
  }
  builtIter = viewIter;
  float jit = sliders[S_JIT].value, ang = sliders[S_ANGLE].value, decay = formDecay[formIdx];
  float taper = pow(0.05, thinning), branch = pow(0.2, thinning);
  plant = new Plant(sentence, ang, jit, decay, taper, branch);
  // Referenz ohne Zufall: Skalierung und Stammposition hängen nur von ihr ab
  refPlant = (jit == 0) ? plant : new Plant(sentence, ang, 0, decay, taper, branch);
}

boolean treeChanged() {
  for (int k = 0; k < sliders.length; k++) {
    if (sliders[k].value != lastTree[k]) return true;
  }
  return false;
}

// ---------- Animation ----------

void stopAnimation() {
  animActive = playing = false;
  noLoop();
}

void togglePlay() {
  if (!animActive || (!playing && int(pos) >= plant.s.length())) {   // starten bzw. am Ende von vorn beginnen
    animActive = playing = true;
    pos = 0;
  } else if (playing) {
    playing = false;                                                   // Pause
    noLoop();
    return;
  } else {
    playing = true;                                                    // Fortsetzen
  }
  lastMs = millis();
  loop();
}

// Fortschritt zeitbasiert erhöhen; am Ende endet die Animation, der vollständige Baum bleibt stehen
void advanceAnimation() {
  int now = millis();
  float dt = min((now - lastMs) / 1000.0, 0.1);
  lastMs = now;
  if (!animActive || !playing) return;
  float len = plant.s.length();
  float dur = (6 + 3 * viewIter) * animSlow;   // Dauer in Sekunden (höhere Iterationen dauern länger)
  pos = min(len, pos + dt * len / dur);
  if (pos >= len) stopAnimation();
}

// Klick auf die Zeitleiste oder ein Symbol startet bei laufender Pause eine pausierte Animation an dieser Stelle
void jumpTo(float newPos) {
  if (!animActive) {
    animActive = true;
    playing = false;
  }
  pos = newPos;
}

// ---------- Hilfsfunktionen für Text, Maus und Formen ----------

// Text mit Schrift, Größe, Farbe und Ausrichtung zeichnen
void put(PFont f, float size, color c, int hAlign, int vAlign, String t, float x, float y) {
  textFont(f);
  textSize(size);
  fill(c);
  textAlign(hAlign, vAlign);
  text(t, x, y);
}

void put(PFont f, float size, color c, int hAlign, String t, float x, float y) {
  put(f, size, c, hAlign, BASELINE, t, x, y);
}

// wie put, aber die Schrift wird so weit verkleinert, dass der Text in maxW passt
void putFit(PFont f, float size, float maxW, color c, int hAlign, int vAlign, String t, float x, float y) {
  textFont(f);
  textSize(size);
  while (textWidth(t) > maxW && size > 10) textSize(size -= 0.5);
  fill(c);
  textAlign(hAlign, vAlign);
  text(t, x, y);
}

// Mausposition in Layout-Koordinaten (das Bild ist um den Faktor ui skaliert)
float mx() { return mouseX / ui; }
float my() { return mouseY / ui; }

boolean inRect(float x, float y, float w, float h) {
  return mx() >= x && mx() <= x + w && my() >= y && my() <= y + h;
}

boolean inRect(float[] r) {
  return inRect(r[0], r[1], r[2], r[3]);
}

// ---------- Zeitleiste ----------

float tlY() {
  return btnY() + btnH + 40;
}

// Springt zur Stelle der Zeitleiste: die ganze Breite entspricht den Symbolen der aktuellen Iteration
void applyTimeline() {
  jumpTo(constrain(map(mx(), tlX, tlX + tlW, 0, 1), 0, 1) * plant.s.length());
}

void drawTimeline() {
  float y = tlY();
  int len = plant.s.length();
  put(sans, 15, cInk, LEFT, "Zeitleiste", tlX, y - 18);
  put(sans, 15, cInk, RIGHT, "Iteration " + viewIter, tlX + tlW, y - 18);

  float kx = tlX + tlW * (animActive ? constrain(pos / max(1, len), 0, 1) : 1);
  strokeWeight(6);
  stroke(lerpColor(cPanel, cInk, 0.45));
  line(tlX, y, tlX + tlW, y);
  stroke(cInk);
  line(tlX, y, kx, y);
  strokeWeight(2);                             // Anfang und Ende der Iteration
  line(tlX, y - 9, tlX, y + 9);
  line(tlX + tlW, y - 9, tlX + tlW, y + 9);
  noStroke();
  put(sans, 13, cInk, LEFT, "0", tlX, y + 26);
  put(sans, 13, cInk, RIGHT, len + " Symbole", tlX + tlW, y + 26);
  ellipse(kx, y, draggingTL ? 20 : 16, draggingTL ? 20 : 16);
}

// ---------- Szene ----------

// Skalierung und Position nur aus dem Referenzbaum (ohne Zufall) bestimmen:
// Der Stamm steht dadurch immer mittig an derselben Stelle, auch wenn "Zufall" verändert wird.
void fit(Plant ref, float x0, float y0, float x1, float y1) {
  float halfW = max(max(abs(ref.minX), abs(ref.maxX)), 0.001);
  float h = max(ref.maxY - ref.minY, 0.001);
  fsc = min(min((x1 - x0) / 2 / halfW, (y1 - y0) / h), 90) * segFactor;
  fox = (x0 + x1) / 2;
  foy = y1 - fsc * ref.maxY;
}

float sx(float x) { return fox + fsc * x; }
float sy(float y) { return foy + fsc * y; }

// Oberkante der Wiese (leicht wellig)
float meadowTop(float x) {
  return groundY + sin(x * 0.018) * 4 + sin(x * 0.047 + 1.3) * 2.5;
}

// Himmel mit Farbverlauf
void drawSky() {
  background(cSkyBottom);
  pushMatrix();
  resetMatrix();                                       // Verlauf in echten Bildschirmpixeln zeichnen (keine Streifen durch die Skalierung)
  strokeWeight(1);
  float yEnd = (groundY + 10) * ui;
  for (float y = 0; y <= yEnd; y++) {
    stroke(lerpColor(cSkyTop, cSkyBottom, y / yEnd));
    line(0, y, width, y);
  }
  popMatrix();
}

void drawMeadow() {
  noStroke();
  fill(cGround);
  beginShape();
  vertex(0, H);
  for (float x = 0; x <= W; x += 8) vertex(x, meadowTop(x));
  vertex(W, meadowTop(W));
  vertex(W, H);
  endShape(CLOSE);
}

// Zufällig verteilte Blumen auf der Wiese (einmalig erzeugt): x, y, Stiellänge, Neigung, Größe, Farbe
void makeFlowers() {
  randomSeed(3);
  flowers = new float[70][];
  for (int i = 0; i < flowers.length; i++) {
    float x = random(panelW + 16, W - 16);
    float y = meadowTop(x) + random(8, H - groundY - 22);
    flowers[i] = new float[] { x, y, random(9, 16), random(-3, 3), random(2.4, 3.8), int(random(4)) };
  }
}

void drawFlower(float[] f) {
  float hx = f[0] + f[3], hy = f[1] - f[2], r = f[4];
  stroke(cLeaf);                                     // Stiel
  strokeWeight(1.3);
  line(f[0], f[1], hx, hy);
  noStroke();
  fill(cLeaf);                                       // kleines Blatt am Stiel
  ellipse(f[0] + f[3] * 0.5 + 2, f[1] - f[2] * 0.45, 4, 2);
  fill(petal[int(f[5])]);                            // fünf Blütenblätter
  for (int k = 0; k < 5; k++) {
    float ang = TWO_PI * k / 5 + f[3];
    ellipse(hx + cos(ang) * r * 0.9, hy + sin(ang) * r * 0.9, r * 1.3, r * 1.3);
  }
  fill(cText);                                       // Mitte
  ellipse(hx, hy, r * 0.9, r * 0.9);
}

// Blumen hinter (kleineres y) oder vor (größeres y) dem Baum zeichnen
void drawFlowers(boolean front) {
  for (float[] f : flowers) {
    if ((f[1] >= baseY) == front) drawFlower(f);
  }
}

// Ein Segment als Trapez, das von der Anfangs- zur Enddicke schmaler wird (Farbe wird vorher gesetzt)
void trapezoid(float[] g) {
  float ax = sx(g[0]), ay = sy(g[1]), ex = sx(g[2]), ey = sy(g[3]);
  float w0 = stemOn ? max(1, stemWidth * g[4]) : 1.6, w1 = stemOn ? max(1, stemWidth * g[5]) : 1.6;   // aus = dünne Linien
  float dx = ex - ax, dy = ey - ay;
  float d = max(0.0001, sqrt(dx * dx + dy * dy));
  float nx = -dy / d * 0.5, ny = dx / d * 0.5;        // halbe Normale
  quad(ax + nx * w0, ay + ny * w0, ax - nx * w0, ay - ny * w0,
       ex - nx * w1, ey - ny * w1, ex + nx * w1, ey + ny * w1);
  ellipse(ex, ey, w1, w1);                             // runde Verbindung zum nächsten Segment
}

void drawTrunk(int nSegs, boolean highlightLast) {
  noStroke();
  if (stemOn) {                                       // weicher Schatten am Fuß
    fill(cText, 45);
    ellipse(sx(0), sy(0) + 2, stemWidth * 3.2 + 10, 9);
  }
  fill(cStem);
  for (int i = 0; i < nSegs; i++) trapezoid(plant.segs.get(i));
  if (highlightLast && nSegs > 0) {                    // aktuell gezeichnetes Segment hervorheben
    fill(255, 150, 40);
    trapezoid(plant.segs.get(nSegs - 1));
  }
}

void drawLeaves(int nLeaves) {
  if (!leavesOn) return;
  noStroke();
  for (int i = 0; i < nLeaves; i++) {
    float[] lf = plant.leaves.get(i);
    fill(lerpColor(cLeafDark, cLeafLight, (i * 37 % 100) / 100.0));   // leichte Farbvariation pro Blatt
    pushMatrix();
    translate(sx(lf[0]), sy(lf[1]));
    rotate(lf[2]);
    ellipse(0, -leafL / 2, leafW, leafL);
    popMatrix();
  }
}

// Markierung an der Stelle, an der die Turtle gerade zeichnet
void drawMarker(int idx) {
  float x = sx(plant.px[idx]), y = sy(plant.py[idx]);
  noStroke();
  fill(255, 150, 40, 90);
  ellipse(x, y, 34, 34);
  noFill();
  stroke(255, 150, 40);
  strokeWeight(3);
  ellipse(x, y, 20, 20);
  noStroke();
  fill(255, 150, 40);
  ellipse(x, y, 7, 7);
}

// ---------- Formel ----------

// Textfeld oben rechts: links Pflanze, Axiom und Fortschritt, rechts die Regeln der Pflanze, darunter
// der String der aktuellen Iteration (drei Zeilen sichtbar, der Rest per Mausrad oder Scrollleiste).
// Während der Animation läuft die orange Markierung am aktuellen Symbol, der Ausschnitt scrollt automatisch mit.
void drawFormula(int n) {
  fBx = panelW + 30;
  fBy = 12;
  fBw = W - panelW - 60;
  fBh = fTop + (fLines - 1) * fLineH + 12;
  noStroke();
  fill(245, 238, 220, 228);
  rect(fBx, fBy, fBw, fBh, 12);

  String s = plant.s;
  int len = s.length();

  // Linke Spalte: Pflanze, Axiom, Fortschritt
  put(sansB, 18, cInk, LEFT, formName[formIdx], fBx + 14, fBy + 22);
  put(sans, 15, cInk, LEFT, "Axiom: " + formAxiom[formIdx], fBx + 14, fBy + 42);
  put(sans, 15, cInk, LEFT, "Iteration " + viewIter + "  ·  " + (animActive ? "Symbol " + n + " von " + len : len + " Symbole"), fBx + 14, fBy + 62);

  // Rechte Spalte: alle Regeln der gewählten Pflanze
  float rx = fBx + 330;
  stroke(cInk, 60);
  strokeWeight(1);
  line(rx - 16, fBy + 12, rx - 16, fBy + 84);
  noStroke();
  put(sansB, 14, cInk, LEFT, "REGELN", rx, fBy + 22);
  String[] ls = ruleLines();
  for (int i = 0; i < ls.length && i < 3; i++) put(mono, 14, cInk, LEFT, ls[i], rx, fBy + 42 + i * 19);

  // Formel (String der Iteration)
  textFont(mono);
  textSize(15);
  fCw = textWidth("W");
  fPerLine = max(10, int((fBw - 14 - 34) / fCw));          // rechts bleibt Platz für die Scrollleiste
  int totalLines = (len + fPerLine - 1) / fPerLine;
  maxScroll = max(0, totalLines - fLines);

  int cur = (animActive && n > 0) ? n - 1 : -1;
  if (cur >= 0) {
    int curLine = cur / fPerLine;
    if (curLine != lastCurLine) {                          // Markierung in neue Zeile gewandert: mitscrollen
      if (curLine < scrollLine || curLine > scrollLine + fLines - 1) scrollLine = max(0, curLine - 1);
      lastCurLine = curLine;
    }
  } else {
    lastCurLine = -1;
  }
  scrollLine = constrain(scrollLine, 0, maxScroll);

  textAlign(LEFT, BASELINE);
  int start = scrollLine * fPerLine;
  for (int k = 0; k < fLines * fPerLine && start + k < len; k++) {
    int idx = start + k;
    float tx = fBx + 14 + (k % fPerLine) * fCw, ty = fBy + fTop + (k / fPerLine) * fLineH;
    if (idx == cur) {                                      // aktuelles Symbol markieren
      fill(255, 170, 50);
      rect(tx - 1, ty - 15, fCw + 2, fLineH, 3);
    }
    fill(cInk, (animActive && idx >= n) ? 100 : 255);      // noch nicht ausgeführte Symbole heller
    text(s.charAt(idx), tx, ty);
  }

  // Scrollleiste mit Pfeil-Buttons (nur wenn der String nicht ins Feld passt)
  sbX = fBx + fBw - 28;
  upY = fBy + 8;
  dnY = fBy + fBh - 22;
  trY0 = upY + 18;
  trY1 = dnY - 4;
  if (maxScroll > 0) {
    fill(cInk, 45);
    rect(sbX, upY, 16, 14, 4);
    rect(sbX, dnY, 16, 14, 4);
    fill(cInk);
    triangle(sbX + 8, upY + 4, sbX + 3, upY + 10, sbX + 13, upY + 10);
    triangle(sbX + 3, dnY + 4, sbX + 13, dnY + 4, sbX + 8, dnY + 10);
    fill(cInk, 30);
    rect(sbX + 3, trY0, 10, trY1 - trY0, 5);
    thumbH = max(16, (trY1 - trY0) * fLines / totalLines);
    fill(cInk, 170);
    rect(sbX + 3, trY0 + (trY1 - trY0 - thumbH) * scrollLine / maxScroll, 10, thumbH, 5);
  }
}

// Index des Symbols unter der Maus (oder -1)
int symbolAt(float mx, float my) {
  float x0 = fBx + 14, y0 = fBy + fTop - 15;
  if (mx < x0 || mx >= x0 + fPerLine * fCw || my < y0) return -1;
  int k = floor((my - y0) / fLineH);
  if (k < 0 || k >= fLines) return -1;
  int idx = (scrollLine + k) * fPerLine + int((mx - x0) / fCw);
  return (idx < plant.s.length()) ? idx : -1;
}

void scrollToMouse() {
  float span = max(1, (trY1 - trY0) - thumbH);
  scrollLine = constrain(round(map(my() - thumbH / 2 - trY0, 0, span, 0, maxScroll)), 0, maxScroll);
}

// Klick ins Textfeld: Scrollleiste, Pfeil-Buttons oder Symbol
void pressFormula() {
  if (maxScroll > 0 && mx() >= sbX) {
    if (inRect(sbX, upY, 16, 14)) scrollLine = max(0, scrollLine - 1);
    else if (inRect(sbX, dnY, 16, 14)) scrollLine = min(maxScroll, scrollLine + 1);
    else if (inRect(sbX, trY0, 16, trY1 - trY0)) {
      draggingScroll = true;
      scrollToMouse();
    }
    return;
  }
  int idx = symbolAt(mx(), my());
  if (idx >= 0) jumpTo(idx + 1);
}

// ---------- Hauptschleife ----------

void draw() {
  scale(ui);                           // gesamte Oberfläche skaliert mit der Bildschirmhöhe
  for (Slider s : sliders) s.update();
  stemWidth = formStem[formIdx];
  if (animActive && int(sliders[S_ITER].value) != int(lastTree[S_ITER])) stopAnimation();   // Iteration geändert: Animation beenden
  if (!animActive) viewIter = int(sliders[S_ITER].value);
  if (viewIter != builtIter || treeChanged()) rebuild();
  advanceAnimation();

  int len = plant.s.length();
  int n = animActive ? constrain(int(pos), 0, len) : len;          // Anzahl ausgeführter Symbole
  int nSegs = (n > 0) ? plant.segAt[n - 1] : 0;
  int nLeaves = (n > 0) ? plant.leafAt[n - 1] : 0;

  fit(refPlant, panelW + 40, 12 + fTop + (fLines - 1) * fLineH + 12 + 16, W - 40, baseY);
  drawSky();
  drawMeadow();
  drawFlowers(false);
  drawTrunk(nSegs, animActive && n > 0 && plant.s.charAt(n - 1) == 'F');
  drawLeaves(nLeaves);
  drawFlowers(true);
  if (animActive && n > 0) drawMarker(n - 1);
  drawFormula(n);
  drawPanel();
}

// ---------- Bedienfeld ----------

float btnY() {
  return gridY0 + 2 * gridH + gridGapY + 18;
}

// Rechteck des Pflanzen-Buttons i: 0 = einfache Formel, 1 bis 4 = Pflanzen im 2x2-Raster
float[] formRect(int i) {
  if (i == 0) return new float[] { 28, simpleY, 244, simpleH };
  int k = i - 1;
  return new float[] { 28 + (k % 2) * (gridW + gridGapX), gridY0 + (k / 2) * (gridH + gridGapY), gridW, gridH };
}

// Überschrift mit Linie
void section(String name, float y, float xEnd) {
  put(sansB, 17, cInk, LEFT, name, 28, y);
  stroke(cInk, 140);
  strokeWeight(1);
  line(28 + textWidth(name) + 10, y - 5, xEnd, y - 5);
}

// Schalter (Ein/Aus) rechts neben einer Überschrift
void drawToggleAt(float hdrY, boolean on) {
  float y = hdrY - 17;
  noStroke();
  fill(on ? cInk : lerpColor(cPanel, cInk, 0.45));
  rect(togX, y, togW, togH, togH / 2);
  fill(cPanel);
  ellipse(on ? togX + togW - togH / 2 : togX + togH / 2, y + togH / 2, togH - 6, togH - 6);
}

// Einfache Formel (zeigt die Formel) und 2x2-Raster mit den Pflanzen (zeigen nur den Namen)
void drawFormButtons() {
  noStroke();
  for (int i = 0; i < formName.length; i++) {
    float[] r = formRect(i);
    boolean act = (i == formIdx);
    fill(cInk, act ? 255 : 45);
    rect(r[0], r[1], r[2], r[3], 10);
    color c = act ? cCream : cInk;
    float cx = r[0] + r[2] / 2, cy = r[1] + r[3] / 2 - 1;
    if (i == 0) put(mono, 15, c, CENTER, CENTER, "F → " + formRules[0][0][1], cx, cy);
    else putFit(sansB, 16, r[2] - 16, c, CENTER, CENTER, formName[i], cx, cy);
  }
}

void drawButtons() {
  float y = btnY(), my = y + btnH / 2;
  noStroke();
  fill(cInk);
  rect(resetX, y, btnW, btnH, 10);
  fill(cLeaf);
  rect(playX, y, btnW, btnH, 10);
  putFit(sansB, 15, btnW - 16, cCream, CENTER, CENTER, "Zurücksetzen", resetX + btnW / 2, my - 1);
  if (playing) {                                         // Pause-Symbol
    rect(playX + 14, my - 8, 5, 16);
    rect(playX + 23, my - 8, 5, 16);
  } else {                                               // Play-Symbol
    triangle(playX + 14, my - 8, playX + 14, my + 8, playX + 28, my);
  }
  putFit(sansB, 15, btnW - 50, cCream, LEFT, CENTER, playing ? "Pause" : (animActive ? "Weiter" : "Play"), playX + 42, my - 1);
}

void drawPanel() {
  noStroke();
  fill(cPanel);
  rect(0, 0, panelW, H);
  for (int i = 0; i < 6; i++) {                        // Schatten zur Szene hin
    stroke(cInk, 28 - i * 5);
    line(panelW + i, 0, panelW + i, H);
  }
  noStroke();
  put(sansB, 24, cInk, LEFT, "L-System Baum", 28, 46);

  section("STRUKTUR", 88, 272);
  for (Slider s : sliders) s.show();
  section("STAMM", stemHdrY, 218);
  drawToggleAt(stemHdrY, stemOn);
  section("BLÄTTER", leafHdrY, 218);
  drawToggleAt(leafHdrY, leavesOn);
  section("PFLANZEN", plantHdrY, 272);
  drawFormButtons();
  drawButtons();
  drawTimeline();
}

class Slider {
  String label, unit;
  float x = 28, y, w = 244, minV, maxV, value, def;
  int dec;
  boolean dragging = false;

  Slider(String label, float y, float minV, float maxV, float value, int dec, String unit) {
    this.label = label;
    this.y = y;
    this.minV = minV;
    this.maxV = maxV;
    this.value = def = value;
    this.dec = dec;
    this.unit = unit;
  }

  boolean over() {
    return mx() >= x - 10 && mx() <= x + w + 10 && my() >= y - 14 && my() <= y + 14;
  }

  void update() {
    if (!dragging) return;
    value = constrain(map(mx(), x, x + w, minV, maxV), minV, maxV);
    float m = pow(10, dec);
    value = round(value * m) / m;                       // auf Anzeigegenauigkeit runden
  }

  String fmt() {
    if (unit.equals("%")) return round(value * 100) + " %";
    return (dec == 0 ? str(int(value)) : nf(value, 1, dec)) + unit;
  }

  void show() {
    put(sans, 15, cInk, LEFT, label, x, y - 18);
    put(sans, 15, cInk, RIGHT, fmt(), x + w, y - 18);
    float kx = map(value, minV, maxV, x, x + w);
    strokeWeight(6);
    stroke(lerpColor(cPanel, cInk, 0.45));             // Schiene
    line(x, y, x + w, y);
    stroke(cInk);                                      // gefüllter Teil
    line(x, y, kx, y);
    noStroke();
    fill(cInk);
    ellipse(kx, y, dragging ? 20 : 16, dragging ? 20 : 16);
  }
}

// ---------- Eingaben ----------

// Was liegt unter der Maus? Pflanzen-Buttons 0 bis 4, sonst eine der Konstanten, Regler ab SLIDER0 (-1 = nichts)
final int RESET = 10, PLAY = 11, STEM = 12, LEAF = 13, TIMELINE = 14, FORMULA = 15, SLIDER0 = 20;

int hit() {
  for (int i = 0; i < formName.length; i++) {
    if (inRect(formRect(i))) return i;
  }
  if (inRect(resetX, btnY(), btnW, btnH)) return RESET;
  if (inRect(playX, btnY(), btnW, btnH)) return PLAY;
  if (inRect(togX, stemHdrY - 17, togW, togH)) return STEM;
  if (inRect(togX, leafHdrY - 17, togW, togH)) return LEAF;
  if (inRect(tlX - 10, tlY() - 14, tlW + 20, 28)) return TIMELINE;
  if (inRect(fBx, fBy, fBw, fBh) && (symbolAt(mx(), my()) >= 0 || (maxScroll > 0 && mx() >= sbX))) return FORMULA;
  for (int i = 0; i < sliders.length; i++) {
    if (sliders[i].over()) return SLIDER0 + i;
  }
  return -1;
}

void mousePressed() {
  int h = hit();
  if (h >= 0 && h < formName.length) {
    if (h != formIdx) applyForm(h);
  } else if (h == RESET) {
    applyForm(formIdx);                                // Standardwerte der gewählten Pflanze
  } else if (h == PLAY) {
    togglePlay();
  } else if (h == STEM) {
    stemOn = !stemOn;
  } else if (h == LEAF) {
    leavesOn = !leavesOn;
  } else if (h == TIMELINE) {
    draggingTL = true;
    applyTimeline();
  } else if (h == FORMULA) {
    pressFormula();
  } else if (h >= SLIDER0) {
    sliders[h - SLIDER0].dragging = true;
  }
  redraw();
}

void mouseDragged() {
  if (draggingTL) applyTimeline();
  if (draggingScroll) scrollToMouse();
  redraw();
}

void mouseReleased() {
  for (Slider s : sliders) s.dragging = false;
  draggingTL = draggingScroll = false;
  redraw();
}

void mouseWheel(processing.event.MouseEvent event) {
  if (inRect(fBx, fBy, fBw, fBh) && maxScroll > 0) {
    scrollLine = constrain(scrollLine + event.getCount() * 3, 0, maxScroll);
    redraw();
  }
}

void mouseMoved() {
  cursor(hit() >= 0 ? HAND : ARROW);
}

void keyPressed(processing.event.KeyEvent event) {
  if (key == ' ') {                                    // Leertaste = Play/Pause
    togglePlay();
  } else if (animActive && !playing) {                 // Pfeiltasten nur im pausierten Zustand (Shift: 10 Symbole)
    int k = event.isShiftDown() ? 10 : 1;
    if (keyCode == RIGHT) pos = constrain(int(pos) + k, 0, plant.s.length());
    else if (keyCode == LEFT) pos = constrain(int(pos) - k, 0, plant.s.length());
  }
  redraw();
}
