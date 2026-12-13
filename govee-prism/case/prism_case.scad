// Корпус контроллера подсветки Govee Prism (комната сына) — кабель ламп выведен глухо, с «восьмёркой» (ESP32 + 74AHCT125 на перфоплате 70x50 + LM2596HVS)
// Извещение №1 (12.12.2026): гнездо питания на ЛЕВОЙ стенке, выход кабеля на правой; ESP32 замерена 53 мм -> зазор сзади 10; кабель из корпуса круглый, Ø = CABLE_D. Печать PETG.
// Все размеры в мм. Меняйте параметры ниже, затем F6 (Render) и F7 (Export STL).
// part = "box" — корпус, "lid" — крышка, "lock" — «восьмёрка» для кабеля, "both" — всё рядом.

part = "both";

// ---- плата ----
PCB_L = 70;  PCB_W = 50;  PCB_T = 1.6;
COMP_H = 25;          // высота самого высокого элемента над платой
STANDOFF_H = 5;       // высота стоек под платой
HOLE_INSET = 2.5;     // центр крепёжного отверстия платы от её края
// ---- модуль питания ----
BUCK_L = 43;  BUCK_W = 21;
// ---- зазоры и стенки ----
LEFT_BAY = 20;   // отсек у левой стенки под заднюю часть гнезда DC с проводами (было: гнездо справа)
CONN_BAY = 16;   // отсек у правой стенки: «восьмёрка» (4 мм) и изгиб кабеля (было 32 с гнездом DC)
GAP = 4;  CLR = 10;  CLR_LEFT = LEFT_BAY;  CLR_FRONT = 1;  // сзади: ESP32 (замер 53 мм) выступает за перфоплату на 8,5 -> зазор 1,5; слева: мимо угловых бобышек; спереди вплотную (USB-C)
WALL = 2.2;  FLOOR = 2;  LID = 2;
// ---- отверстия ----
DC_D = 12;            // гнездо питания: резьба Ø12 (замер)
DC_FLAT = 11;         // две лыски, размер под ключ 11 (замер 12.12)
DC_TOL = 0.3;         // зазор на печать
// ---- кабель, выходящий из корпуса (12.12: удлинитель к лампам КРУГЛЫЙ) ----
CABLE_D = 5.3;        // наружный Ø кабеля, замер
CAB_H = max(7, CABLE_D + 1);  CAB_W = CAB_H + 3;   // прорезь под кабель (глухой вывод), скруглённая; не меньше 10×7, чтобы корпус, напечатанный 12.12, остался годным

USB_WINDOW = false;  // 13.12: окна USB нет — прошивка по Wi-Fi (OTA), при сбое снять крышку
USB_W = 18;  USB_H = 12;   // выемка под штекер USB-C (13.12: 10→12, запас на неточную высоту)
USB_RECESS = 5.5;           // на сколько разъём утоплен от переднего края перфоплаты
USB_X = 16;           // центр USB-C от левого края платы
USB_Z_ABOVE_PCB = 14;  // центр USB-C над верхом перфоплаты: ESP в гнёздах-«мама» (13.12, оценка по фото; было 19,5 без замера — окно выше на ~5,5)


$fn = 48;

IN_X = CLR_LEFT + PCB_L + GAP + BUCK_W + CONN_BAY;
CONN_Z = FLOOR + 18;   // высота центра гнезда питания
CAB_Z = FLOOR + 9;     // высота центра прорези кабеля
IN_Y = CLR_FRONT + max(PCB_W, BUCK_L) + CLR;
IN_Z = STANDOFF_H + PCB_T + COMP_H + 4;
OX = IN_X + 2*WALL;  OY = IN_Y + 2*WALL;  OZ = FLOOR + IN_Z;
GX_Y = WALL + IN_Y/2 - 10;
DC_Y = WALL + IN_Y/2 + 11;
pcb_x0 = WALL + CLR_LEFT;  pcb_y0 = WALL + CLR_FRONT;
buck_x0 = pcb_x0 + PCB_L + GAP;  buck_y0 = WALL + CLR_FRONT + (max(PCB_W, BUCK_L) - BUCK_L)/2;
USB_Z = FLOOR + STANDOFF_H + PCB_T + USB_Z_ABOVE_PCB;
B = 7;
corners = [[WALL, WALL], [OX-WALL-B, WALL], [WALL, OY-WALL-B], [OX-WALL-B, OY-WALL-B]];

module box() {
  difference() {
    union() {
      difference() { cube([OX, OY, OZ]); translate([WALL, WALL, FLOOR]) cube([IN_X, IN_Y, IN_Z+1]); }
      for (c = corners) translate([c[0], c[1], 0]) cube([B, B, OZ]);
      // тоннель-выемка к USB-C
      if (USB_WINDOW) translate([pcb_x0+USB_X-USB_W/2-1.2, 0, USB_Z-USB_H/2-1.2])
        cube([USB_W+2.4, pcb_y0+USB_RECESS-0.5, USB_H+2.4]);
      // скос 45° под тоннелем — печать без поддержек
      if (USB_WINDOW) hull() {
        translate([pcb_x0+USB_X-USB_W/2-1.2, WALL, USB_Z-USB_H/2-1.2-0.01]) cube([USB_W+2.4, pcb_y0+USB_RECESS-0.5-WALL, 0.01]);
        translate([pcb_x0+USB_X-USB_W/2-1.2, WALL, USB_Z-USB_H/2-1.2-(pcb_y0+USB_RECESS-0.5-WALL)]) cube([USB_W+2.4, 0.01, pcb_y0+USB_RECESS-0.5-WALL]);
      }
      // стойки платы
      for (dx = [HOLE_INSET, PCB_L-HOLE_INSET], dy = [HOLE_INSET, PCB_W-HOLE_INSET])
        translate([pcb_x0+dx, pcb_y0+dy, 0]) cylinder(h=FLOOR+STANDOFF_H, r=3);
      // рамка под LM2596HVS
      translate([buck_x0-2, buck_y0-2, 0]) difference() {
        cube([BUCK_W+4, BUCK_L+4, FLOOR+4]);
        translate([1.5, 1.5, FLOOR]) cube([BUCK_W+1, BUCK_L+1, 5]);
      }
    }
    // отверстия под саморезы крышки M3
    for (c = corners) translate([c[0]+B/2, c[1]+B/2, OZ-14]) cylinder(h=15, r=1.3);
    // отверстия в стойках под саморезы M2
    for (dx = [HOLE_INSET, PCB_L-HOLE_INSET], dy = [HOLE_INSET, PCB_W-HOLE_INSET])
      translate([pcb_x0+dx, pcb_y0+dy, FLOOR+0.01]) cylinder(h=STANDOFF_H, r=0.9);
    // гнездо питания (левая стенка)
    translate([-1, DC_Y, CONN_Z]) intersection() {
      rotate([0, 90, 0]) cylinder(h=WALL+2, r=(DC_D+DC_TOL)/2);
      translate([0, -(DC_D+2)/2, -(DC_FLAT+DC_TOL)/2]) cube([WALL+2, DC_D+2, DC_FLAT+DC_TOL]);   // лыски сверху и снизу
    }
    // прорезь под кабель (скруглённая)
    hull() for (dy = [-(CAB_W-CAB_H)/2, (CAB_W-CAB_H)/2])
      translate([OX-WALL-1, GX_Y+dy, CAB_Z]) rotate([0, 90, 0]) cylinder(h=WALL+2, r=CAB_H/2);
    // выемка USB-C: от наружной стенки до разъёма
    if (USB_WINDOW) translate([pcb_x0+USB_X-USB_W/2, -1, USB_Z-USB_H/2]) cube([USB_W, pcb_y0+USB_RECESS+0.5, USB_H]);
  }
}

module lid() {
  tol = 0.3; lt = 1.5; lh = 2.5;
  difference() {
    union() {
      cube([OX, OY, LID]);
      translate([WALL+tol, WALL+tol, LID]) difference() {
        cube([IN_X-2*tol, IN_Y-2*tol, lh]);
        translate([lt, lt, -1]) cube([IN_X-2*tol-2*lt, IN_Y-2*tol-2*lt, lh+2]);
      }
    }
    for (c = corners) {
      translate([c[0]-0.3, c[1]-0.3, LID]) cube([B+0.6, B+0.6, lh+1]);
      translate([c[0]+B/2, c[1]+B/2, -1]) cylinder(h=LID+2, r=1.7);
    }
    // вентиляция над модулем питания
    for (i = [0:4]) translate([buck_x0+2+i*4, buck_y0+4, -1]) cube([2, BUCK_L-8, LID+2]);
  }
}

if (part == "box")  box();
if (part == "lid")  lid();
// «восьмёрка» — разгрузка кабеля: кабель через одно кольцо, изгиб, через второе
RING_GAP = 1.0;  RING_WALL = 2.4;  LOCK_T = 4;  BRIDGE = 4;
// Сборка: вертикально к правой стенке изнутри, A напротив прорези, B — ВВЕРХ.
// Кабель: прорезь -> A -> петля через перемычку -> B -> хвост между деталью и стенкой -> к плате.
module lock() {
  hd = CABLE_D + RING_GAP;  od = hd + 2*RING_WALL;  pitch = hd + BRIDGE;  ch = 0.8;
  difference() {
    hull() { cylinder(h=LOCK_T, d=od); translate([pitch, 0, 0]) cylinder(h=LOCK_T, d=od); }
    for (cx = [0, pitch]) translate([cx, 0, 0]) {
      translate([0, 0, -1]) cylinder(h=LOCK_T+2, d=hd);
      translate([0, 0, -0.001]) cylinder(h=ch, d1=hd+2*ch, d2=hd);          // фаски
      translate([0, 0, LOCK_T-ch+0.001]) cylinder(h=ch, d1=hd, d2=hd+2*ch);
    }
  }
}

if (part == "lock") lock();
if (part == "both") { box(); translate([0, OY+10, 0]) lid(); translate([0, -30, 0]) lock(); }
