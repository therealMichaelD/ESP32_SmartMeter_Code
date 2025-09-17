import processing.serial.*;
import javax.swing.JOptionPane;
import java.io.File;

Serial myPort;
String input = "";

// parsed values
float voltage, current, power, energy, charge;
// display copies (for pause)
float dispV, dispI, dispP, dispE, dispQ;

// history buffers
ArrayList<Float> histV, histI, histP;
int maxHistory;

// logging
PrintWriter csv;
boolean logging = false;
int sampleCnt = 0;

// controls
boolean paused = false;
boolean useSI = false;
float voltageThresh = Float.NaN;

// styling
color bgColor        = #1E1E2E;
color panelColor     = color(30, 30, 40, 220);
color titleColor     = #F8F8F2;
color textColor      = #C0C0C0;
color highlightColor = #FF5555;
color graphVColor    = #8BE9FD;
color graphIColor    = #F1FA8C;
color graphPColor    = #FF79C6;

void setup() {
  // Increased canvas for better layout
  size(1200, 850);
  smooth();
  println(Serial.list());
  myPort = new Serial(this, Serial.list()[3], 9600);
  myPort.bufferUntil('\n');
  textFont(createFont("Verdana", 14));

  maxHistory = width - 300;
  histV = new ArrayList<Float>();
  histI = new ArrayList<Float>();
  histP = new ArrayList<Float>();
  csv = null;
}

void draw() {
  background(bgColor);

  // Title & Clock
  fill(titleColor);
  textAlign(CENTER, TOP);
  textSize(28);
  text("ESP32 Smart Power Meter", width/2, 20);

  fill(textColor);
  textAlign(RIGHT, TOP);
  textSize(14);
  text(nf(hour(), 2) + ":" + nf(minute(), 2) + ":" + nf(second(), 2), width - 20, 24);

  // Draw panels for readability
  drawPanel(20, 70, 380, 180);
  drawPanel(width - 300, 70, 260, 220);

  // Numeric Readouts
  fill(textColor);
  textAlign(LEFT, TOP);
  textSize(18);
  text("Voltage: " + nf(dispV, 1, 3) + " V", 40, 100);
  text("Current: " + nf(dispI * (useSI ? 0.001 : 1), 1, 3) + (useSI ? " A" : " mA"), 40, 140);
  text("Power:   " + nf(dispP * (useSI ? 0.001 : 1), 1, 3) + (useSI ? " W" : " mW"), 40, 180);
  text("Energy:  " + nf(dispE, 1, 3) + " mWh", 40, 220);
  text("Charge:  " + nf(dispQ, 1, 3) + " mAh", 40, 260);

  // Controls Menu
  String[] menu = {
    "[L] Toggle Logging (CSV)",
    "[P] Pause/Resume Display",
    "[C] Clear Graphs",
    "[R] Reset Energy/Charge",
    "[U] Toggle Units (mA/A, mW/W)",
    "[T] Set Voltage Threshold"
  };
  fill(textColor);
  textAlign(LEFT, TOP);
  textSize(14);
  int mx = width - 280;
  int my = 100;
  text("Controls:", mx, my);
  for (int i = 0; i < menu.length; i++) {
    text(menu[i], mx, my + 30 + i * 25);
  }

  // Logging Status
  fill(logging ? highlightColor : textColor);
  textSize(14);
  textAlign(LEFT, TOP);
  text(logging ? "Logging: ON" : "Logging: OFF", mx, my + 30 + menu.length * 25 + 20);

  // Graph layout adjustments
  int graphX   = 250;
  int graphW   = width - graphX - 40;
  int graphY0  = 320;
  int graphH   = 140;
  int spacing  = 40;

  drawGraph(histV, "Voltage", "V", graphX, graphY0, graphW, graphH, graphVColor, 1);
  drawGraph(histI, "Current", useSI ? "A" : "mA", graphX, graphY0 + (graphH + spacing), graphW, graphH, graphIColor, useSI ? 0.001 : 1);
  drawGraph(histP, "Power", useSI ? "W" : "mW", graphX, graphY0 + 2 * (graphH + spacing), graphW, graphH, graphPColor, useSI ? 0.001 : 1);
}

void serialEvent(Serial p) {
  String line = trim(p.readStringUntil('\n'));
  if (line != null && line.contains("Bus_V")) {
    try {
      String[] parts = split(line, "  ");
      voltage = float(split(parts[0], "=")[1].replace("V", "").trim());
      current = float(split(parts[2], "=")[1].replace("mA", "").trim());
      power   = float(split(parts[3], "=")[1].replace("mW", "").trim());
      energy  = float(split(parts[4], "=")[1].replace("mWh", "").trim());
      charge  = float(split(parts[5], "=")[1].replace("mAh", "").trim());

      if (!paused) {
        dispV = voltage;
        dispI = current;
        dispP = power;
        dispE = energy;
        dispQ = charge;
        appendAndCull(histV, dispV);
        appendAndCull(histI, dispI);
        appendAndCull(histP, dispP);
      }

      if (logging && csv != null) {
        sampleCnt++;
        csv.println(sampleCnt + "," + millis() + "," + nf(voltage, 1, 3) + "," + nf(current, 1, 3)
                    + "," + nf(power, 1, 3) + "," + nf(energy, 1, 3) + "," + nf(charge, 1, 3));
        csv.flush();
      }
    } catch (Exception e) {
      println("Parse error: " + line);
    }
  }
}

void keyPressed() {
  if (key == 'l' || key == 'L') {
    if (!logging) selectOutput("Save CSV file:", "fileSelected");
    else {
      logging = false;
      if (csv != null) {
        csv.flush(); csv.close(); csv = null;
      }
      println("Logging stopped.");
    }
  }
  if (key == 'p' || key == 'P') paused = !paused;
  if (key == 'c' || key == 'C') { histV.clear(); histI.clear(); histP.clear(); }
  if (key == 'r' || key == 'R') { energy = charge = 0; dispE = dispQ = 0; }
  if (key == 'u' || key == 'U') useSI = !useSI;
  if (key == 't' || key == 'T') {
    String thr = JOptionPane.showInputDialog("Enter voltage threshold (V):");
    if (thr != null && thr.length() > 0) {
      try { voltageThresh = float(thr); } catch (Exception e) {}
    }
  }
}

public void fileSelected(File sel) {
  if (sel != null) {
    csv = createWriter(sel.getAbsolutePath());
    csv.println("Sample,Timestamp(ms),Voltage (V),Current (mA),Power (mW),Energy (mWh),Charge (mAh)");
    csv.flush(); sampleCnt = 0; logging = true;
  }
}

void appendAndCull(ArrayList<Float> buf, float v) {
  buf.add(v);
  if (buf.size() > maxHistory) buf.remove(0);
}

void drawPanel(int x, int y, int w, int h) {
  noStroke(); fill(panelColor); rect(x, y, w, h, 10);
}

void drawGraph(ArrayList<Float> buf, String title, String unit, int x, int y, int w, int h, color col, float conv) {
  // panel background
  noStroke(); fill(panelColor); rect(x - 10, y - 30, w + 20, h + 50, 10);

  // axes
  stroke(textColor); strokeWeight(1);
  line(x, y, x, y + h);
  line(x, y + h, x + w, y + h);

  // title
  fill(titleColor); textSize(16); textAlign(LEFT, BOTTOM);
  text(title + " (" + unit + ")", x, y - 40);

  if (buf.size() < 2) return;

  // auto-scale
  float mn = Float.MAX_VALUE, mx = -Float.MAX_VALUE;
  for (float v : buf) { float vc = v * conv; mn = min(mn, vc); mx = max(mx, vc); }
  if (mn == mx) mx = mn + 1;

  // grid & labels
  textSize(12); textAlign(RIGHT, CENTER); stroke(#44475A);
  for (int i = 0; i <= 5; i++) {
    float yy = y + map(i, 0, 5, h, 0);
    float val = map(i, 0, 5, mn, mx);
    line(x, yy, x + w, yy);
    noStroke(); fill(textColor); text(nf(val, 1, 2), x - 8, yy);
    stroke(#44475A);
  }

  // threshold line
  if (title.equals("Voltage") && !Float.isNaN(voltageThresh)) {
    stroke(highlightColor); strokeWeight(2);
    float ty = y + map(voltageThresh, mn, mx, h, 0);
    line(x, ty, x + w, ty);
    strokeWeight(1);
  }

  // plot trace
  noFill(); stroke(col); strokeWeight(2);
  beginShape();
  for (int i = 0; i < buf.size(); i++) {
    float vx = x + map(i, 0, buf.size() - 1, 0, w);
    float vy = y + map(buf.get(i) * conv, mn, mx, h, 0);
    vertex(vx, vy);
  }
  endShape();
}
