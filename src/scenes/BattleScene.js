import Phaser from 'phaser';
import {
  GRID_SIZE,
  COL_LABELS,
  ROW_LABELS,
  GAME_MODES,
  COMMANDERS
} from '../shared/constants.js';
import {
  getUnitCells,
  canPlaceUnit,
  getRemainingRealCells
} from '../shared/BoardEngine.js';
import { resolveFireShot } from '../shared/AmmoSystem.js';
import {
  useEvacuatorSkill,
  useSonarSkill,
  useFogSkill
} from '../shared/CommanderSkills.js';
import {
  chooseAISkillAction,
  executeAISkill,
  chooseAIShot
} from '../shared/TacticalAI.js';
import {
  createRadarBackground,
  createTacticalButton,
  drawIsoBoardBase,
  addIsoBoardLabels,
  drawIsoCellDiamond,
  drawSunkUnitZone,
  gridToIso,
  screenToGrid,
  createIsoUnitContainer,
  renderIsoUnitSprites,
  createCommanderBadge
} from '../utils/RadarRenderer.js';
import { SoundFX } from '../utils/SoundSynthesizer.js';
import { NetClient } from '../network/NetworkManager.js';

/**
 * TASK-08: Single-Main-Board Dynamic Perspective Battle Scene
 * Rule:
 * - On your turn -> Main center map displays the ENEMY MAP (for attacking/scanning).
 * - On opponent's turn -> Main center map displays YOUR OWN MAP (watching enemy shots land on your fleet).
 * - During Akira Sato's EVACUATOR skill (or manual peek toggle) -> Displays YOUR OWN MAP to relocate ship, then switches back to ENEMY MAP.
 */
export class BattleScene extends Phaser.Scene {
  constructor() {
    super('BattleScene');
  }

  init(data) {
    this.mode = data.mode || GAME_MODES.PVE_AI;
    this.roomCode = data.roomCode || null;
    this.playerIndex = data.playerIndex ?? 0;
    this.currentTurn = data.currentTurn ?? 0; // 0 = P1, 1 = P2/AI

    this.p1Board = data.p1Board;
    this.p2Board = data.p2Board;

    this.selectedAmmo = 'STANDARD';
    this.activeSkillMode = null; // null | 'SONAR_AIM' | 'EVAC_PICK' | 'EVAC_PLACE'
    this.evacSelectedUnitId = null;
    this.evacOrientation = 'H';

    this.manualPeekOwnBoard = false;
    this.hoverCell = null;
    this.isAnimatingAction = false;
    this.animWatchdogTimer = null;
    this.passCurtainOpen = false;
  }

  setAnimatingLock(flag) {
    this.isAnimatingAction = Boolean(flag);
    if (this.animWatchdogTimer) {
      this.animWatchdogTimer.remove();
      this.animWatchdogTimer = null;
    }
    if (flag) {
      // Safety auto-recovery: never allow animation lock to freeze game longer than 3.0s
      this.animWatchdogTimer = this.time.delayedCall(3000, () => {
        if (this.isAnimatingAction) {
          console.warn('[BattleScene] Watchdog: animation lock auto-released to prevent hang.');
          this.isAnimatingAction = false;
          this.redrawReticleOnly();
        }
      });
    }
  }

  /**
   * Returns { myBoard, enemyBoard, isMyTurn, viewingEnemyMap, myCommander, enemyCommander }
   */
  getPerspective() {
    let myBoard;
    let enemyBoard;
    let isMyTurn;

    if (this.mode === GAME_MODES.ONLINE_PVP) {
      isMyTurn = this.currentTurn === this.playerIndex;
      myBoard = this.p1Board;
      enemyBoard = this.p2Board;
    } else if (this.mode === GAME_MODES.LOCAL_PVP) {
      const isP1 = this.currentTurn === 0;
      myBoard = isP1 ? this.p1Board : this.p2Board;
      enemyBoard = isP1 ? this.p2Board : this.p1Board;
      isMyTurn = !this.passCurtainOpen;
    } else {
      // PVE_AI
      myBoard = this.p1Board;
      enemyBoard = this.p2Board;
      isMyTurn = this.currentTurn === 0;
    }

    // Core rule requested by user:
    // - When it's my turn -> Show Enemy Map (unless using EVACUATOR skill on own fleet or manually peeking)
    // - When it's opponent's turn -> Show My Own Map so I watch opponent fire at my ships!
    const isEvacMode =
      this.activeSkillMode === 'EVAC_PICK' || this.activeSkillMode === 'EVAC_PLACE';
    const viewingEnemyMap = isMyTurn && !isEvacMode && !this.manualPeekOwnBoard;

    return {
      myBoard,
      enemyBoard,
      isMyTurn,
      viewingEnemyMap,
      myCommander: COMMANDERS[myBoard.commanderId] || COMMANDERS.SPLITTER,
      enemyCommander: COMMANDERS[enemyBoard.commanderId] || COMMANDERS.SONAR
    };
  }

  create() {
    const { width } = this.scale;
    createRadarBackground(this);

    if (this.input.mouse) {
      this.input.mouse.disableContextMenu();
    }

    // Expanded Centered 10x10 3D Duel Field Tactical Map
    this.boardSpec = {
      style: 'DUEL_FIELD',
      centerX: Math.floor(width / 2),
      topY: 126,
      bottomY: 572,
      topWidth: 500,
      bottomWidth: 700,
      slabDepth: 24
    };

    // Top Header
    this.add.text(28, 16, '⚔️ TRUNG TÂM CHỈ HUY TÁC CHIẾN // ANOTHER BATTLE', {
      fontFamily: '"JetBrains Mono", monospace',
      fontSize: '14px',
      fontStyle: '700',
      color: '#00F5D4'
    });

    createTacticalButton(
      this,
      width - 105,
      27,
      160,
      34,
      '◄ RỜI TRẬN ĐẤU',
      () => {
        if (this.mode === GAME_MODES.ONLINE_PVP) {
          NetClient.clearListeners();
          NetClient.disconnect();
        }
        this.scene.start('MenuScene');
      },
      { primaryColor: 0x64748b, fontSize: '12px' }
    );

    // Build Center Map Frame
    this.buildCenterBoardFrame();

    // Build Left Panel (Allied Commander & Fleet Status)
    this.buildLeftAlliedPanel();

    // Build Right Panel (Enemy Commander, Turn Status & Combat Log)
    this.buildRightEnemyPanel();

    // Build Bottom Weapons & Skill Dock
    this.buildBottomWeaponsDock();

    // Build Pass-and-Play Curtain for Local PvP
    this.buildPassAndPlayCurtain();

    // Rotate shortcut R / SPACE during Evacuator relocation
    const rotateEvac = () => {
      if (this.activeSkillMode === 'EVAC_PLACE') {
        this.evacOrientation = this.evacOrientation === 'H' ? 'V' : 'H';
        SoundFX.playClick(620);
        this.redrawReticleOnly();
      }
    };
    this.input.keyboard.on('keydown-R', rotateEvac);
    this.input.keyboard.on('keydown-SPACE', rotateEvac);

    if (this.mode === GAME_MODES.ONLINE_PVP) {
      this.setupOnlineBattleEvents();
    }

    this.sweepGraphics = this.add.graphics().setDepth(5);
    this.sweepAngle = 0;

    this.refreshHUD();
    this.redrawAll();
  }

  update(time, delta) {
    if (!this.sweepGraphics || !this.boardSpec) return;
    this.sweepAngle = (this.sweepAngle + delta * 0.0012) % (Math.PI * 2);
    const center = gridToIso(5, 5, this.boardSpec);
    const rx = this.boardSpec.topWidth * 0.45;
    const ry = (this.boardSpec.bottomY - this.boardSpec.topY) * 0.42;

    this.sweepGraphics.clear();
    const { viewingEnemyMap } = this.getPerspective();
    const sweepCol = viewingEnemyMap ? 0xfef08a : 0xffffff;

    // 2.5D Elliptical radar sweep beam (warm gold/white contrast against blue sea)
    this.sweepGraphics.lineStyle(1.5, sweepCol, 0.32);
    this.sweepGraphics.lineBetween(
      center.x,
      center.y,
      center.x + Math.cos(this.sweepAngle) * rx,
      center.y + Math.sin(this.sweepAngle) * ry
    );
    this.sweepGraphics.lineStyle(1, sweepCol, 0.14);
    this.sweepGraphics.strokeEllipse(center.x, center.y, rx * 1.3, ry * 1.3);

    // Animate Volumetric Arctic Smoke Fog Puffs when active
    if (this.fogActiveMode && this.fogPuffs) {
      const sec = time * 0.001;
      const dt = Math.min(delta, 50) * 0.001;
      const alphaMul = this.fogActiveMode === 'BLIND' ? 1.0 : 0.88;
      for (const p of this.fogPuffs) {
        p.sprite.x += p.vx * dt;
        p.sprite.y = p.baseY + Math.sin(sec * p.bobSpeed + p.phase) * p.bobAmp;
        p.sprite.rotation += p.rotSpeed * dt;
        p.sprite.alpha = Math.min(1, (p.baseAlpha + Math.sin(sec * 0.9 + p.phase) * 0.06) * alphaMul);
        if (p.sprite.x > p.maxX) p.sprite.x = p.minX;
        if (p.sprite.x < p.minX) p.sprite.x = p.maxX;
      }
    }
  }

  ensureSmokePuffTexture() {
    if (this.textures.exists('cic_smoke_puff')) return;
    const size = 192;
    const tex = this.textures.createCanvas('cic_smoke_puff', size, size);
    const ctx = tex.getContext();
    ctx.clearRect(0, 0, size, size);

    // Multi-lobe ultra-dense cloud puff for thick impenetrable Arctic smokescreen
    const lobes = [
      [96, 96, 86, 0.96],
      [62, 92, 66, 0.86],
      [130, 98, 68, 0.86],
      [92, 64, 64, 0.82],
      [104, 126, 62, 0.8]
    ];
    for (const [cx, cy, r, peak] of lobes) {
      const grad = ctx.createRadialGradient(cx, cy, r * 0.14, cx, cy, r);
      grad.addColorStop(0, `rgba(226, 236, 246, ${peak})`);
      grad.addColorStop(0.5, `rgba(148, 163, 184, ${peak * 0.9})`);
      grad.addColorStop(0.82, `rgba(71, 85, 105, ${peak * 0.45})`);
      grad.addColorStop(1, 'rgba(30, 41, 59, 0)');
      ctx.fillStyle = grad;
      ctx.beginPath();
      ctx.arc(cx, cy, r, 0, Math.PI * 2);
      ctx.fill();
    }
    tex.refresh();
  }

  buildVolumetricFogLayer() {
    this.ensureSmokePuffTexture();
    const top = gridToIso(0, 0, this.boardSpec);
    const right = gridToIso(GRID_SIZE, 0, this.boardSpec);
    const bottom = gridToIso(GRID_SIZE, GRID_SIZE, this.boardSpec);
    const left = gridToIso(0, GRID_SIZE, this.boardSpec);
    const center = gridToIso(5, 5, this.boardSpec);

    this.fogActiveMode = null; // null | 'BLIND' | 'DEFENSE'
    this.fogBounds = { top, right, bottom, left, center };

    // Strict geometry mask matching the exact 10x10 map trapezoid (applied directly on scene sprites)
    const maskG = this.make.graphics({ x: 0, y: 0, add: false });
    maskG.fillStyle(0xffffff, 1);
    maskG.fillPoints([top, right, bottom, left], true);
    const boardMask = maskG.createGeometryMask();

    // Base mist graphics directly on scene, strictly inside the 10x10 board
    this.fogBaseGraphics = this.add.graphics().setDepth(10).setVisible(false);

    // 84 Heavy Overlapping Volumetric Smoke Clouds clipped strictly inside the map frame
    this.fogPuffs = [];
    const tints = [0xf1f5f9, 0xcbd5e1, 0x94a3b8, 0x64748b, 0x475569];

    for (let i = 0; i < 84; i++) {
      const rowRatio = (i % 10) / 9;
      const py = top.y + 8 + rowRatio * (bottom.y - top.y - 16);
      const rowLeft = top.x + rowRatio * (left.x - top.x);
      const rowRight = right.x + rowRatio * (bottom.x - right.x);
      const px = rowLeft + ((i * 67) % Math.max(40, rowRight - rowLeft));
      const scale = 1.15 + rowRatio * 0.78 + (i % 3) * 0.22;

      const sprite = this.add.image(px, py, 'cic_smoke_puff')
        .setDepth(11)
        .setVisible(false)
        .setMask(boardMask)
        .setScale(scale * 1.25, scale * 0.76)
        .setTint(tints[i % tints.length])
        .setRotation((i * 1.1) % (Math.PI * 2));

      this.fogPuffs.push({
        sprite,
        baseY: py,
        vx: (i % 2 === 0 ? 1 : -0.75) * (15 + (i % 5) * 5),
        bobSpeed: 0.65 + (i % 4) * 0.25,
        bobAmp: 6 + (i % 3) * 4,
        rotSpeed: (i % 2 === 0 ? 1 : -1) * (0.06 + (i % 3) * 0.03),
        phase: i * 0.65,
        baseAlpha: 0.86 + (i % 3) * 0.06,
        minX: rowLeft - 40,
        maxX: rowRight + 40
      });
    }

    // Crisp CIC Warning Pill centered over the fog bank
    this.fogBadgeBg = this.add.rectangle(center.x, center.y, 380, 38, 0x07111f, 0.92)
      .setDepth(13)
      .setVisible(false);
    this.fogBadgeBg.setStrokeStyle(1.5, 0xf59e0b, 0.95);

    this.fogBadgeText = this.add.text(center.x, center.y, '', {
      fontFamily: '"JetBrains Mono", monospace',
      fontSize: '12px',
      fontStyle: '700',
      color: '#FBBF24'
    }).setOrigin(0.5).setDepth(14).setVisible(false);
  }

  setFogState(mode, turnsRemaining = 0) {
    this.fogActiveMode = mode; // null | 'BLIND' | 'DEFENSE'
    const visible = Boolean(mode);

    if (this.fogBaseGraphics) {
      this.fogBaseGraphics.clear();
      this.fogBaseGraphics.setVisible(visible);
      if (visible && this.fogBounds) {
        const { top, right, bottom, left } = this.fogBounds;
        const depth = this.boardSpec?.slabDepth ?? 22;
        if (mode === 'BLIND') {
          // 100% opaque thick Arctic fog strictly inside the 10x10 map frame
          this.fogBaseGraphics.fillStyle(0x28384c, 1.0);
          this.fogBaseGraphics.fillPoints([top, right, bottom, left], true);
          this.fogBaseGraphics.lineStyle(2, 0x94a3b8, 0.85);
          this.fogBaseGraphics.strokePoints([top, right, bottom, left], true);
        } else {
          // Heavy defensive smoke blanket strictly inside the 10x10 map frame
          this.fogBaseGraphics.fillStyle(0x243447, 0.82);
          this.fogBaseGraphics.fillPoints([top, right, bottom, left], true);
          this.fogBaseGraphics.lineStyle(1.5, 0x2dd4bf, 0.65);
          this.fogBaseGraphics.strokePoints([top, right, bottom, left], true);
        }
      }
    }

    if (this.fogPuffs) {
      for (const p of this.fogPuffs) {
        p.sprite.setVisible(visible);
      }
    }

    if (this.fogBadgeBg && this.fogBadgeText) {
      this.fogBadgeBg.setVisible(visible);
      this.fogBadgeText.setVisible(visible);
      if (mode === 'BLIND') {
        this.fogBadgeText.setText(`🌫️ SƯƠNG MÙ CHE KHUẤT TẦM NHÌN — CÒN ${turnsRemaining} LƯỢT`);
        this.fogBadgeText.setColor('#FBBF24');
        this.fogBadgeBg.setStrokeStyle(1.5, 0xf59e0b, 0.95);
      } else if (mode === 'DEFENSE') {
        this.fogBadgeText.setText(`🌫️ SƯƠNG MÙ ĐANG BẢO VỆ HẠM ĐỘI — ĐỊCH BỊ MÙ (${turnsRemaining} LƯỢT)`);
        this.fogBadgeText.setColor('#2DD4BF');
        this.fogBadgeBg.setStrokeStyle(1.5, 0x2dd4bf, 0.9);
      }
    }
  }

  playFogDeployFX() {
    this.ensureSmokePuffTexture();
    const center = gridToIso(5, 5, this.boardSpec);
    for (let i = 0; i < 14; i++) {
      const angle = (i / 14) * Math.PI * 2;
      const dist = 40 + (i % 3) * 55;
      const puff = this.add.image(center.x, center.y, 'cic_smoke_puff')
        .setDepth(25)
        .setScale(0.35)
        .setAlpha(0.85)
        .setTint(i % 2 === 0 ? 0xe2e8f0 : 0x94a3b8);
      this.tweens.add({
        targets: puff,
        x: center.x + Math.cos(angle) * dist * 2.1,
        y: center.y + Math.sin(angle) * dist * 1.15,
        scaleX: 1.85,
        scaleY: 1.25,
        alpha: 0,
        rotation: (i % 2 === 0 ? 1 : -1) * 1.4,
        duration: 950 + (i % 4) * 120,
        ease: 'Cubic.easeOut',
        onComplete: () => puff.destroy()
      });
    }
  }

  buildCenterBoardFrame() {
    // Outer frame graphics (redrawn dynamically to match Allied vs Enemy theme)
    this.frameGraphics = this.add.graphics();

    // Top Map Mode Banner
    this.mapHeaderTitle = this.add.text(
      this.boardSpec.centerX,
      78,
      'RADAR MỤC TIÊU ĐỐI PHƯƠNG (BẤM ĐỂ KHAI HỎA)',
      {
        fontFamily: '"Chakra Petch", sans-serif',
        fontSize: '16.5px',
        fontStyle: '700',
        color: '#FFE66D'
      }
    ).setOrigin(0.5);

    addIsoBoardLabels(this, this.boardSpec, '12px');

    this.isoUnitRig = createIsoUnitContainer(this, this.boardSpec);
    this.boardGraphics = this.add.graphics();
    this.buildVolumetricFogLayer();
    this.fxGraphics = this.add.graphics().setDepth(12);

    // Single Interactive Zone over the Center 10x10 2.5D Duel Field
    const gridZone = this.add
      .zone(
        this.boardSpec.centerX - this.boardSpec.bottomWidth / 2,
        this.boardSpec.topY,
        this.boardSpec.bottomWidth,
        this.boardSpec.bottomY - this.boardSpec.topY
      )
      .setOrigin(0, 0)
      .setInteractive({ useHandCursor: true });

    gridZone.on('pointermove', (pointer) => {
      const { x: gx, y: gy } = screenToGrid(pointer.x, pointer.y, this.boardSpec);
      const newHover =
        gx >= 0 && gx < GRID_SIZE && gy >= 0 && gy < GRID_SIZE ? { x: gx, y: gy } : null;
      if (
        (this.hoverCell === null && newHover !== null) ||
        (this.hoverCell !== null && newHover === null) ||
        (this.hoverCell && newHover && (this.hoverCell.x !== newHover.x || this.hoverCell.y !== newHover.y))
      ) {
        this.hoverCell = newHover;
        this.redrawReticleOnly();
      }
    });

    gridZone.on('pointerout', () => {
      if (this.hoverCell !== null) {
        this.hoverCell = null;
        this.redrawReticleOnly();
      }
    });

    gridZone.on('pointerdown', (pointer) => {
      if (pointer.rightButtonDown() || (pointer.button && pointer.button === 2)) {
        if (this.activeSkillMode === 'EVAC_PLACE') {
          this.evacOrientation = this.evacOrientation === 'H' ? 'V' : 'H';
          SoundFX.playClick(620);
          this.redrawReticleOnly();
        }
        return; // Ignore right-clicks for shooting
      }

      const { x: gx, y: gy } = screenToGrid(pointer.x, pointer.y, this.boardSpec);
      if (gx >= 0 && gx < GRID_SIZE && gy >= 0 && gy < GRID_SIZE) {
        this.handleCenterBoardClick(gx, gy);
      }
    });
  }

  buildLeftAlliedPanel() {
    const lx = 136;

    const panelBg = this.add.rectangle(lx, 336, 244, 480, 0x0b1728, 0.92);
    panelBg.setStrokeStyle(1.5, 0x26415e, 0.92);

    this.add.text(lx, 118, '🛡️ HẠM ĐỘI ĐỒNG MINH', {
      fontFamily: '"Chakra Petch", sans-serif',
      fontSize: '14.5px',
      fontStyle: '700',
      color: '#2DD4BF'
    }).setOrigin(0.5);

    this.myBadgeContainer = this.add.container(lx - 74, 178);

    this.myCmdNameText = this.add.text(lx - 30, 148, '', {
      fontFamily: '"Chakra Petch", sans-serif',
      fontSize: '15px',
      fontStyle: '700',
      color: '#FFFFFF'
    });

    this.myCmdSkillText = this.add.text(lx - 30, 170, '', {
      fontFamily: '"JetBrains Mono", monospace',
      fontSize: '11px',
      color: '#4ADE80'
    });

    this.myHpText = this.add.text(lx - 30, 192, 'HP: 22/22 Ô', {
      fontFamily: '"JetBrains Mono", monospace',
      fontSize: '13px',
      fontStyle: '700',
      color: '#FFE66D'
    });

    // Fleet ship status list
    this.add.text(lx, 240, 'ĐƠN VỊ', {
      fontFamily: '"JetBrains Mono", monospace',
      fontSize: '10.5px',
      color: '#64748B'
    }).setOrigin(0.5);

    this.myFleetListContainer = this.add.container(0, 0);

    // Quick Peek Toggle Button
    this.peekMapBtn = createTacticalButton(
      this,
      lx,
      534,
      224,
      44,
      '👁️ XEM BẢN ĐỒ NHÀ',
      () => {
        const { isMyTurn } = this.getPerspective();
        if (!isMyTurn || this.isAnimatingAction) return;
        this.manualPeekOwnBoard = !this.manualPeekOwnBoard;
        SoundFX.playClick(640);
        this.refreshHUD();
        this.redrawAll();
      },
      { primaryColor: 0xffe66d, fontSize: '12px' }
    );
  }

  buildRightEnemyPanel() {
    const rx = 1144;

    const panelBg = this.add.rectangle(rx, 336, 244, 480, 0x0b1728, 0.92);
    panelBg.setStrokeStyle(1.5, 0x26415e, 0.92);

    // Active Turn Banner at Top of Right Panel
    this.turnBannerBg = this.add.rectangle(rx, 144, 224, 62, 0x081322, 0.96);
    this.turnBannerBg.setStrokeStyle(1.5, 0x2dd4bf, 0.9);

    this.turnText = this.add.text(rx, 133, '🟢 LƯỢT CỦA BẠN', {
      fontFamily: '"Chakra Petch", sans-serif',
      fontSize: '16.5px',
      fontStyle: '700',
      color: '#4ADE80'
    }).setOrigin(0.5);

    this.turnSubText = this.add.text(rx, 156, 'Đang hiện: Bản đồ Địch', {
      fontFamily: '"JetBrains Mono", monospace',
      fontSize: '10px',
      color: '#E2F1FF'
    }).setOrigin(0.5);

    // Enemy Commander Info
    this.add.text(rx, 200, '🎯 CHỈ HUY ĐỐI PHƯƠNG', {
      fontFamily: '"Chakra Petch", sans-serif',
      fontSize: '14px',
      fontStyle: '700',
      color: '#FF6B35'
    }).setOrigin(0.5);

    this.enBadgeContainer = this.add.container(rx - 74, 256);

    this.enCmdNameText = this.add.text(rx - 30, 228, '', {
      fontFamily: '"Chakra Petch", sans-serif',
      fontSize: '15px',
      fontStyle: '700',
      color: '#FFFFFF'
    });

    this.enCmdSkillText = this.add.text(rx - 30, 250, '', {
      fontFamily: '"JetBrains Mono", monospace',
      fontSize: '11px',
      color: '#FF859B'
    });

    this.enHpText = this.add.text(rx - 30, 272, 'HP: 22/22 Ô', {
      fontFamily: '"JetBrains Mono", monospace',
      fontSize: '13px',
      fontStyle: '700',
      color: '#FF6B35'
    });

    // Combat Log Box
    this.add.text(rx, 326, 'NHẬT KÝ', {
      fontFamily: '"JetBrains Mono", monospace',
      fontSize: '10.5px',
      color: '#64748B'
    }).setOrigin(0.5);

    const logBg = this.add.rectangle(rx, 446, 224, 204, 0x060f1d, 0.94);
    logBg.setStrokeStyle(1, 0x26415e, 0.9);

    this.combatLogText = this.add.text(
      rx,
      446,
      'Sẵn sàng tác chiến!\nChọn ô trên bản đồ địch để khai hỏa.',
      {
        fontFamily: '"Chakra Petch", sans-serif',
        fontSize: '13px',
        fontStyle: '600',
        color: '#E2EDF8',
        align: 'center',
        wordWrap: { width: 206 }
      }
    ).setOrigin(0.5);
  }

  buildBottomWeaponsDock() {
    const dockY = 652;
    const dockBg = this.add.rectangle(640, dockY, 1230, 80, 0x081322, 0.95);
    dockBg.setStrokeStyle(1.5, 0x26415e, 0.92);

    // 1. Standard 1x1 Ammo Button
    this.btnAmmoStandard = createTacticalButton(
      this,
      195,
      dockY,
      260,
      54,
      '🎯 ĐẠN THƯỜNG',
      () => this.selectAmmo('STANDARD'),
      {
        primaryColor: 0x2dd4bf,
        fontSize: '15.5px'
      }
    );

    // 2. Cluster 3x3 Ammo Button
    this.btnAmmoCluster = createTacticalButton(
      this,
      475,
      dockY,
      260,
      54,
      '💥 ĐẠN CHÙM (1)',
      () => this.selectAmmo('CLUSTER'),
      {
        primaryColor: 0xf97316,
        fontSize: '15.5px'
      }
    );

    // 3. Ricochet +2 Ammo Button
    this.btnAmmoRicochet = createTacticalButton(
      this,
      755,
      dockY,
      260,
      54,
      '⚡ ĐẠN NẢY (1)',
      () => this.selectAmmo('RICOCHET'),
      {
        primaryColor: 0xf59e0b,
        fontSize: '15.5px'
      }
    );

    // 4. Commander Skill Button
    this.btnCommanderSkill = createTacticalButton(
      this,
      1060,
      dockY,
      310,
      54,
      '⚡ KỸ NĂNG',
      () => this.triggerCommanderSkillButton(),
      {
        primaryColor: 0xc084fc,
        fontSize: '15.5px'
      }
    );
  }

  buildPassAndPlayCurtain() {
    const { width, height } = this.scale;
    this.passCurtain = this.add.container(0, 0).setDepth(100);
    this.passCurtain.setVisible(false);

    const overlay = this.add.rectangle(width / 2, height / 2, width, height, 0x030914, 0.98);
    overlay.setInteractive();

    const box = this.add.rectangle(width / 2, height / 2, 580, 280, 0x081b33, 1);
    box.setStrokeStyle(3, 0x00f5d4, 0.9);

    this.curtainTitle = this.add.text(width / 2, height / 2 - 55, 'CHUYỂN GIAO QUYỀN CHỈ HUY', {
      fontFamily: '"Chakra Petch", sans-serif',
      fontSize: '26px',
      fontStyle: '700',
      color: '#00F5D4'
    }).setOrigin(0.5);

    this.curtainSub = this.add.text(
      width / 2,
      height / 2 - 10,
      'Màn hình đã được khóa để bảo mật vị trí tàu.\nHãy trao máy cho người chơi tiếp theo!',
      {
        fontFamily: '"Chakra Petch", sans-serif',
        fontSize: '15px',
        color: '#E2F1FF',
        align: 'center'
      }
    ).setOrigin(0.5);

    const openBtn = createTacticalButton(
      this,
      width / 2,
      height / 2 + 68,
      320,
      58,
      '🔓 MỞ RADAR ĐỐI PHƯƠNG & BẮN',
      () => {
        this.passCurtainOpen = false;
        this.manualPeekOwnBoard = false;
        this.passCurtain.setVisible(false);
        this.refreshHUD();
        this.redrawAll();
      },
      { primaryColor: 0xffe66d, fontSize: '17px' }
    );

    this.passCurtain.add([overlay, box, this.curtainTitle, this.curtainSub, openBtn]);
  }

  selectAmmo(type) {
    const { myBoard, isMyTurn } = this.getPerspective();
    if (!isMyTurn || this.isAnimatingAction) return;

    if (type === 'CLUSTER' && myBoard.ammo.CLUSTER <= 0) {
      SoundFX.playExplosion(false);
      this.combatLogText.setText('❌ Bạn đã sử dụng hết Đạn Chùm 3x3!');
      return;
    }
    if (type === 'RICOCHET' && myBoard.ammo.RICOCHET <= 0) {
      SoundFX.playExplosion(false);
      this.combatLogText.setText('❌ Bạn đã sử dụng hết Đạn Nảy!');
      return;
    }

    this.activeSkillMode = null;
    this.evacSelectedUnitId = null;
    this.manualPeekOwnBoard = false; // Switch back to Enemy Map so player can aim
    this.selectedAmmo = type;
    SoundFX.playClick(700);
    this.refreshHUD();
    this.redrawAll();
  }

  triggerCommanderSkillButton() {
    const { myBoard, enemyBoard, isMyTurn, myCommander } = this.getPerspective();
    if (!isMyTurn || this.isAnimatingAction) return;

    if (myCommander.phase === 'DEPLOY') {
      this.combatLogText.setText(`ℹ️ Kỹ năng [${myCommander.skillName}] đã được áp dụng khi thiết kế đội hình.`);
      return;
    }

    if (myBoard.skillUsed) {
      SoundFX.playExplosion(false);
      this.combatLogText.setText(`❌ Kỹ năng [${myCommander.skillName}] đã được sử dụng trong trận này!`);
      return;
    }

    // Cancel if already aiming skill
    if (this.activeSkillMode) {
      this.activeSkillMode = null;
      this.evacSelectedUnitId = null;
      this.combatLogText.setText('Đã hủy chế độ kỹ năng. Quay về Bản đồ Đối phương.');
      this.refreshHUD();
      this.redrawAll();
      return;
    }

    if (myCommander.id === 'FOG') {
      if (this.mode === GAME_MODES.ONLINE_PVP) {
        NetClient.send('USE_SKILL', { skillType: 'FOG', params: {} });
        return;
      }

      const res = useFogSkill(myBoard, enemyBoard);
      if (res.valid) {
        SoundFX.playSmokeBomb();
        this.playFogDeployFX();
        this.combatLogText.setText(
          '🌫️ KÍCH HOẠT SƯƠNG MÙ! Bản đồ quan sát của đối phương bị che khuất trong 2 lượt tới.\nBạn vẫn được bắn lượt này!'
        );
        this.refreshHUD();
        this.redrawAll();
      }
    } else if (myCommander.id === 'SONAR') {
      SoundFX.playSonarPing();
      this.manualPeekOwnBoard = false;
      this.activeSkillMode = 'SONAR_AIM';
      this.combatLogText.setText(
        '📡 ĐẠN DÒ TÌM (3x3): Hãy click chọn tâm vùng 3x3 trên Bản đồ Đối phương để quét!'
      );
      this.refreshHUD();
      this.redrawAll();
    } else if (myCommander.id === 'EVACUATOR') {
      const hasUndamaged = myBoard.units.some((u) => u.placed && u.hitCells.length === 0 && !u.isSunk);
      if (!hasUndamaged) {
        SoundFX.playExplosion(false);
        this.combatLogText.setText('❌ Không còn đơn vị nào nguyên vẹn (chưa trúng đạn) để Di Tản!');
        return;
      }
      SoundFX.playSkillActivate();
      this.activeSkillMode = 'EVAC_PICK';
      this.combatLogText.setText(
        '🚁 CHẾ ĐỘ DI TẢN: Đang hiện Bản đồ của bạn — Hãy click chọn 1 tàu nguyên vẹn để di dời!'
      );
      this.refreshHUD();
      this.redrawAll();
    }
  }

  handleCenterBoardClick(gx, gy) {
    if (gx < 0 || gx >= GRID_SIZE || gy < 0 || gy >= GRID_SIZE) return;
    const { myBoard, enemyBoard, isMyTurn, viewingEnemyMap } = this.getPerspective();
    if (!isMyTurn || this.isAnimatingAction) return;

    // 1. If currently in Akira Sato's EVACUATOR skill mode (viewing own board)
    if (this.activeSkillMode === 'EVAC_PICK') {
      const unitId = myBoard.cells[gy][gx].unitId;
      if (!unitId) return;
      const unit = myBoard.units.find((u) => u.id === unitId);
      if (!unit || unit.hitCells.length > 0 || unit.isSunk) {
        SoundFX.playExplosion(false);
        this.combatLogText.setText('⚠️ Chỉ có thể chọn đơn vị CHƯA BỊ BẮN TRÚNG để Di Tản!');
        return;
      }
      this.evacSelectedUnitId = unit.id;
      this.evacOrientation = unit.orientation || 'H';
      this.activeSkillMode = 'EVAC_PLACE';
      SoundFX.playClick(760);
      this.combatLogText.setText(
        `🚁 Đang di tản [${unit.name}]: Click chọn vị trí mới (Nhấn R / Space / Chuột phải để xoay).`
      );
      this.redrawAll();
      return;
    }

    if (this.activeSkillMode === 'EVAC_PLACE') {
      if (this.mode === GAME_MODES.ONLINE_PVP) {
        NetClient.send('USE_SKILL', {
          skillType: 'EVACUATOR',
          params: {
            unitId: this.evacSelectedUnitId,
            x: gx,
            y: gy,
            orientation: this.evacOrientation
          }
        });
        this.activeSkillMode = null;
        this.evacSelectedUnitId = null;
        return;
      }

      const res = useEvacuatorSkill(
        myBoard,
        this.evacSelectedUnitId,
        gx,
        gy,
        this.evacOrientation
      );
      if (!res.valid) {
        SoundFX.playExplosion(false);
        this.combatLogText.setText(`❌ ${res.reason}`);
        return;
      }

      SoundFX.playSkillActivate();
      this.activeSkillMode = null;
      this.evacSelectedUnitId = null;
      this.combatLogText.setText(
        '✔ Đã Di Tản đơn vị thành công! Đã chuyển về Bản đồ Đối phương để bạn bắn lượt này.'
      );
      this.refreshHUD();
      this.redrawAll();
      return;
    }

    // If player is manually peeking at their own board, switch back to enemy board on click
    if (!viewingEnemyMap) {
      this.manualPeekOwnBoard = false;
      SoundFX.playClick(640);
      this.refreshHUD();
      this.redrawAll();
      return;
    }

    // 2. If in Lyra Chen's SONAR_AIM mode on Enemy Map
    if (this.activeSkillMode === 'SONAR_AIM') {
      if (this.mode === GAME_MODES.ONLINE_PVP) {
        NetClient.send('USE_SKILL', {
          skillType: 'SONAR',
          params: { x: gx, y: gy }
        });
        this.activeSkillMode = null;
        return;
      }

      const res = useSonarSkill(myBoard, enemyBoard, gx, gy);
      if (res.valid) {
        SoundFX.playSonarPing();
        this.activeSkillMode = null;
        const count = res.detectedCells.length;
        this.combatLogText.setText(
          count > 0
            ? `📡 SONAR PHÁT HIỆN ${count} Ô CÓ ĐƠN VỊ ĐỊCH! Hãy khai hỏa ngay!`
            : '📡 Khu vực 3x3 vừa quét trống trải. Hãy khai hỏa sang vùng khác!'
        );
        this.refreshHUD();
        this.redrawAll();
      }
      return;
    }

    // 3. Standard Weapon Firing on Enemy Map
    if (this.mode === GAME_MODES.ONLINE_PVP) {
      NetClient.send('FIRE_SHOT', {
        ammoType: this.selectedAmmo,
        x: gx,
        y: gy
      });
      return;
    }

    const shotRes = resolveFireShot(myBoard, enemyBoard, this.selectedAmmo, gx, gy);
    if (!shotRes.valid) {
      SoundFX.playExplosion(false);
      this.combatLogText.setText(`⚠️ ${shotRes.reason}`);
      return;
    }

    if (this.selectedAmmo !== 'STANDARD') {
      this.selectedAmmo = 'STANDARD';
    }

    this.playShotFeedback(shotRes, () => {
      if (shotRes.gameOver) {
        const winnerLabel =
          this.mode === GAME_MODES.LOCAL_PVP
            ? `NGƯỜI CHƠI ${this.currentTurn + 1} CHIẾN THẮNG!`
            : 'CHIẾN THẮNG! HẠM ĐỘI ĐỊCH ĐÃ BỊ TIÊU DIỆT!';
        this.scene.start('ResultScene', {
          mode: this.mode,
          isVictory: true,
          commanderId: this.getPerspective().myCommander.id,
          winnerLabel,
          p1Board: this.p1Board,
          p2Board: this.p2Board
        });
        return;
      }

      if (!shotRes.keepTurn) {
        // Pause briefly so player sees their miss, then switch turn (and switch map!)
        this.setAnimatingLock(true);
        this.time.delayedCall(550, () => {
          this.setAnimatingLock(false);
          this.currentTurn = this.currentTurn === 0 ? 1 : 0;
          this.manualPeekOwnBoard = false;

          if (this.mode === GAME_MODES.LOCAL_PVP) {
            this.showPassCurtainForPlayer(this.currentTurn + 1);
          } else if (this.mode === GAME_MODES.PVE_AI && this.currentTurn === 1) {
            // Switch to player's own map so player watches AI shoot at player's fleet!
            this.setAnimatingLock(true);
            this.refreshHUD();
            this.redrawAll();
            this.time.delayedCall(750, () => this.runAITurn());
            return;
          }
          this.refreshHUD();
          this.redrawAll();
        });
        return;
      }

      this.refreshHUD();
      this.redrawAll();
    });
  }

  runAITurn() {
    if (this.currentTurn !== 1) {
      this.setAnimatingLock(false);
      return;
    }
    this.setAnimatingLock(true);

    try {
      // 1. AI checks active skill
      const aiSkill = chooseAISkillAction(this.p2Board, this.p1Board);
      if (aiSkill) {
        const skillRes = executeAISkill(this.p2Board, this.p1Board, aiSkill);
        if (skillRes && skillRes.valid) {
          if (this.p2Board.commanderId === 'FOG') {
            SoundFX.playSmokeBomb();
            this.playFogDeployFX();
          } else {
            SoundFX.playSkillActivate();
          }
          const aiCmd = COMMANDERS[this.p2Board.commanderId];
          this.combatLogText.setText(
            `🤖 Chỉ huy AI [${aiCmd.name}] vừa kích hoạt kỹ năng: ${aiCmd.skillName}!`
          );
          this.refreshHUD();
          this.redrawAll();
        }
      }

      // 2. AI fires at player's map (currently displayed in center!)
      this.time.delayedCall(650, () => {
        try {
          const shotChoice = chooseAIShot(this.p2Board, this.p1Board);
          let shotRes = resolveFireShot(
            this.p2Board,
            this.p1Board,
            shotChoice.ammoType,
            shotChoice.x,
            shotChoice.y
          );

          // If AI shot returned invalid for any reason, find any valid unshot cell immediately
          if (!shotRes || !shotRes.valid) {
            const fallbackUnshot = [];
            for (let y = 0; y < GRID_SIZE; y++) {
              for (let x = 0; x < GRID_SIZE; x++) {
                if (!this.p1Board.cells[y][x].isShot) {
                  fallbackUnshot.push({ x, y });
                }
              }
            }
            if (fallbackUnshot.length > 0) {
              const fb = fallbackUnshot[Math.floor(Math.random() * fallbackUnshot.length)];
              shotRes = resolveFireShot(this.p2Board, this.p1Board, 'STANDARD', fb.x, fb.y);
            }
          }

          if (!shotRes || !shotRes.valid) {
            // No more valid shots possible
            this.currentTurn = 0;
            this.setAnimatingLock(false);
            this.refreshHUD();
            this.redrawAll();
            return;
          }

          this.playShotFeedback(shotRes, () => {
            if (shotRes.gameOver) {
              this.scene.start('ResultScene', {
                mode: this.mode,
                isVictory: false,
                commanderId: this.p1Commander.id,
                winnerLabel: 'THẤT BẠI! HẠM ĐỘI CỦA BẠN ĐÃ BỊ ĐÁNH CHÌM!',
                p1Board: this.p1Board,
                p2Board: this.p2Board
              });
              return;
            }

            if (shotRes.keepTurn) {
              this.combatLogText.setText(
                '💥 ĐỐI PHƯƠNG BẮN TRÚNG TÀU CỦA BẠN! Đối phương được bắn tiếp lượt nữa!'
              );
              this.setAnimatingLock(true);
              this.refreshHUD();
              this.redrawAll();
              this.time.delayedCall(850, () => this.runAITurn());
            } else {
              // Pause 700ms so player clearly sees where AI missed on their board before switching back to Enemy Map
              this.setAnimatingLock(true);
              this.time.delayedCall(700, () => {
                this.currentTurn = 0;
                this.setAnimatingLock(false);
                this.manualPeekOwnBoard = false;
                this.combatLogText.setText(
                  '🌊 Đối phương bắn trượt! Đã chuyển sang Bản đồ Đối phương — Đến lượt bạn khai hỏa!'
                );
                this.refreshHUD();
                this.redrawAll();
              });
            }
          });
        } catch (innerErr) {
          console.error('[BattleScene] Error in AI shot execution:', innerErr);
          this.currentTurn = 0;
          this.setAnimatingLock(false);
          this.refreshHUD();
          this.redrawAll();
        }
      });
    } catch (outerErr) {
      console.error('[BattleScene] Error in AI turn:', outerErr);
      this.currentTurn = 0;
      this.setAnimatingLock(false);
      this.refreshHUD();
      this.redrawAll();
    }
  }

  playShotFeedback(shotRes, onComplete) {
    this.setAnimatingLock(true);
    SoundFX.playCannonFire(shotRes.ammoType);

    const impacts = shotRes.impacts || [];
    impacts.forEach((imp, idx) => {
      this.time.delayedCall(idx * 150, () => {
        const pt = gridToIso(imp.x + 0.5, imp.y + 0.5, this.boardSpec);
        const cx = pt.x;
        const cy = pt.y;

        // 1. Ricochet bounce lightning arc or tracer streak
        if (idx > 0 && shotRes.ammoType === 'RICOCHET') {
          SoundFX.playRicochetBounce(idx);
          const prev = impacts[idx - 1];
          const prevPt = gridToIso(prev.x + 0.5, prev.y + 0.5, this.boardSpec);
          const px = prevPt.x;
          const py = prevPt.y;
          const arcG = this.add.graphics().setDepth(20);
          arcG.lineStyle(3, 0xffe66d, 0.95);
          arcG.lineBetween(px, py, cx, cy);
          this.tweens.add({
            targets: arcG,
            alpha: 0,
            duration: 280,
            onComplete: () => arcG.destroy()
          });
        } else if (idx === 0) {
          const shell = this.add.circle(640, 610, 5, 0xffe66d, 1).setDepth(20);
          this.tweens.add({
            targets: shell,
            x: cx,
            y: cy,
            duration: 90,
            ease: 'Cubic.easeOut',
            onComplete: () => shell.destroy()
          });
        }

        if (imp.isHit) {
          const isBig = Boolean(imp.unitSunk || imp.decoyRevealed);
          SoundFX.playExplosion(isBig);
          this.cameras.main.shake(isBig ? 220 : 110, isBig ? 0.007 : 0.0035);

          // Fiery shockwave ring
          const ring = this.add.circle(cx, cy, 8, 0xff6b35, 0.95).setDepth(18);
          ring.setStrokeStyle(2.5, 0xffe66d, 1);
          this.tweens.add({
            targets: ring,
            radius: this.cellSize * (isBig ? 1.3 : 0.9),
            alpha: 0,
            duration: isBig ? 520 : 380,
            onComplete: () => ring.destroy()
          });

          // Flying spark embers
          const sparkCount = isBig ? 12 : 7;
          for (let s = 0; s < sparkCount; s++) {
            const ang = (Math.PI * 2 * s) / sparkCount + (Math.random() - 0.5) * 0.4;
            const dist = (isBig ? 38 : 24) + Math.random() * 14;
            const spark = this.add
              .rectangle(cx, cy, 4, 4, s % 2 === 0 ? 0xffe66d : 0xff2a54, 1)
              .setDepth(19);
            this.tweens.add({
              targets: spark,
              x: cx + Math.cos(ang) * dist,
              y: cy + Math.sin(ang) * dist,
              alpha: 0,
              scale: 0.2,
              duration: 360 + Math.random() * 140,
              ease: 'Cubic.easeOut',
              onComplete: () => spark.destroy()
            });
          }

          // Floating tactical callout on sink / decoy
          if (isBig) {
            const label = imp.decoyRevealed ? '👻 MỒI NHỬ!' : '🔥 ĐÁNH CHÌM!';
            const col = imp.decoyRevealed ? '#C77DFF' : '#FFE66D';
            const pop = this.add
              .text(cx, cy - 10, label, {
                fontFamily: '"Chakra Petch", sans-serif',
                fontSize: '15px',
                fontStyle: '700',
                color: col,
                stroke: '#040B14',
                strokeThickness: 4
              })
              .setOrigin(0.5)
              .setDepth(25);
            this.tweens.add({
              targets: pop,
              y: cy - 46,
              alpha: 0,
              duration: 900,
              ease: 'Cubic.easeOut',
              onComplete: () => pop.destroy()
            });
          }
        } else {
          SoundFX.playSplash();
          // Dual cyan water splash ripples
          const r1 = this.add.circle(cx, cy, 5, 0x38bdf8, 0.75).setDepth(18);
          r1.setStrokeStyle(2, 0x7dd3fc, 0.9);
          this.tweens.add({
            targets: r1,
            radius: this.cellSize * 0.68,
            alpha: 0,
            duration: 420,
            onComplete: () => r1.destroy()
          });
        }

        this.redrawAll();
      });
    });

    // Trigger Sinking 3D Animation + Water Plunge FX + Sinking Sound + Banner if any unit sunk
    const allSunkUnits = [
      ...(shotRes.sunkUnits || []),
      ...(shotRes.revealedDecoys || [])
    ];
    if (allSunkUnits.length > 0) {
      const sinkTriggerDelay = Math.max(120, (impacts.length - 1) * 150 + 80);
      this.time.delayedCall(sinkTriggerDelay, () => {
        const { viewingEnemyMap } = this.getPerspective();
        const sunkIds = allSunkUnits.map((u) => u.id).filter(Boolean);
        if (this.isoUnitRig?.threeStage?.triggerSinkingAnimation) {
          this.isoUnitRig.threeStage.triggerSinkingAnimation(sunkIds);
        }
        SoundFX.playShipSunk();
        this.cameras.main.shake(300, 0.009);
        this.playSinkingUnitFX(allSunkUnits);
        this.showSunkUnitBanner(allSunkUnits, viewingEnemyMap);
      });
    }

    const totalDelay = Math.max(440, impacts.length * 160 + (allSunkUnits.length > 0 ? 520 : 260));
    this.time.delayedCall(totalDelay, () => {
      this.setAnimatingLock(false);

      if (shotRes.revealedDecoys && shotRes.revealedDecoys.length > 0) {
        this.combatLogText.setText(
          '👻 PHÁT HIỆN THUYỀN MA MỒI NHỬ! (3 ô vừa bắn hạ là Thuyền Ma mồi nhử)'
        );
      } else if (shotRes.sunkUnits && shotRes.sunkUnits.length > 0) {
        const names = shotRes.sunkUnits.map((u) => u.name).join(', ');
        this.combatLogText.setText(`🔥 ĐÁNH CHÌM [${names.toUpperCase()}]! Được bắn tiếp lượt nữa!`);
      } else if (shotRes.anyHit) {
        this.combatLogText.setText('🎯 BẮN TRÚNG MỤC TIÊU! Được thưởng thêm lượt bắn tiếp theo!');
      } else {
        this.combatLogText.setText('🌊 Đạn rơi xuống biển (Trượt)!');
      }

      if (onComplete) onComplete();
    });
  }

  /**
   * Plays cascading sinking water-foam ripples, secondary blasts & rising smoke plumes along every cell of the sunk unit
   */
  playSinkingUnitFX(sunkUnits) {
    this.ensureSmokePuffTexture();
    const { myBoard, enemyBoard, viewingEnemyMap } = this.getPerspective();
    const activeBoard = viewingEnemyMap ? enemyBoard : myBoard;

    for (const sUnit of sunkUnits) {
      const fullUnit = activeBoard?.units?.find((u) => u.id === sUnit.id) || sUnit;
      const cells = fullUnit?.cells || [];
      const isDecoy = Boolean(fullUnit?.isDecoy || sUnit?.isDecoy);

      cells.forEach((cellPt, idx) => {
        const pt = gridToIso(cellPt.x + 0.5, cellPt.y + 0.5, this.boardSpec);
        this.time.delayedCall(idx * 90, () => {
          // Expanding churning white-cyan water plunge ring
          const foam = this.add.ellipse(pt.x, pt.y, 16, 9, 0xbae6fd, 0.28).setDepth(19);
          foam.setStrokeStyle(2.4, isDecoy ? 0xe879f9 : 0xe0f2fe, 0.95);
          this.tweens.add({
            targets: foam,
            scaleX: 4.2,
            scaleY: 3.6,
            alpha: 0,
            duration: 920,
            ease: 'Cubic.easeOut',
            onComplete: () => foam.destroy()
          });

          // Rising dark smoke + ember plume from the sinking hull
          const plume = this.add.image(pt.x, pt.y - 6, 'cic_smoke_puff')
            .setDepth(21)
            .setScale(0.24)
            .setAlpha(0.85)
            .setTint(isDecoy ? 0xc084fc : idx % 2 === 0 ? 0xf97316 : 0x475569);
          this.tweens.add({
            targets: plume,
            y: pt.y - 68 - Math.random() * 26,
            x: pt.x + (Math.random() - 0.5) * 24,
            scaleX: 0.78,
            scaleY: 0.65,
            alpha: 0,
            rotation: (Math.random() - 0.5) * 1.4,
            duration: 1150,
            ease: 'Sine.easeOut',
            onComplete: () => plume.destroy()
          });
        });
      });
    }
  }

  /**
   * Displays a dramatic Modern Naval CIC Sunk Unit Announcement Banner across the upper center
   */
  showSunkUnitBanner(sunkUnits, isEnemySunk) {
    if (this.activeSunkBanner) {
      this.activeSunkBanner.destroy(true);
      this.activeSunkBanner = null;
    }

    const isDecoy = sunkUnits.some((u) => u.isDecoy);
    const names = sunkUnits.map((u) => (u.name || 'ĐƠN VỊ').toUpperCase()).join(' + ');

    let tagText;
    let mainText;
    let accentHex;
    let textColor;

    if (isDecoy) {
      tagText = '👻 CẢNH BÁO MỒI NHỬ';
      mainText = 'ĐÃ BẮN HẠ THUYỀN MA (MỒI NHỬ)!';
      accentHex = 0xc084fc;
      textColor = '#E879F9';
    } else if (isEnemySunk) {
      tagText = '⚓ XÁC NHẬN TIÊU DIỆT';
      mainText = `ĐÁNH CHÌM: ${names}`;
      accentHex = 0xf59e0b;
      textColor = '#FBBF24';
    } else {
      tagText = '⚠️ CẢNH BÁO TỔN THẤT';
      mainText = `ĐƠN VỊ ĐÃ CHÌM: ${names}`;
      accentHex = 0xef4444;
      textColor = '#FCA5A5';
    }

    const cx = this.scale.width / 2;
    const cy = 175;
    const banner = this.add.container(cx, cy - 26).setDepth(45).setAlpha(0);

    const bg = this.add.rectangle(0, 0, 560, 72, 0x07111f, 0.94);
    bg.setStrokeStyle(2, accentHex, 0.95);
    const leftBar = this.add.rectangle(-277, 0, 6, 72, accentHex, 1);
    const rightBar = this.add.rectangle(277, 0, 6, 72, accentHex, 1);

    const tag = this.add.text(0, -17, tagText, {
      fontFamily: '"JetBrains Mono", monospace',
      fontSize: '12px',
      fontStyle: '700',
      color: textColor
    }).setOrigin(0.5);

    const title = this.add.text(0, 11, mainText, {
      fontFamily: '"Chakra Petch", sans-serif',
      fontSize: '23px',
      fontStyle: '700',
      color: '#FFFFFF',
      stroke: '#040B16',
      strokeThickness: 4
    }).setOrigin(0.5);

    banner.add([bg, leftBar, rightBar, tag, title]);
    this.activeSunkBanner = banner;

    // Slide in -> Hold -> Slide out cleanly
    this.tweens.add({
      targets: banner,
      y: cy,
      alpha: 1,
      duration: 240,
      ease: 'Back.easeOut',
      onComplete: () => {
        this.time.delayedCall(1750, () => {
          if (!banner.scene) return;
          this.tweens.add({
            targets: banner,
            y: cy - 18,
            alpha: 0,
            duration: 320,
            ease: 'Cubic.easeIn',
            onComplete: () => {
              if (this.activeSunkBanner === banner) this.activeSunkBanner = null;
              banner.destroy(true);
            }
          });
        });
      }
    });
  }

  showPassCurtainForPlayer(nextPlayerNum) {
    this.passCurtainOpen = true;
    this.curtainTitle.setText(`ĐẾN LƯỢT NGƯỜI CHƠI ${nextPlayerNum}`);
    this.passCurtain.setVisible(true);
  }

  setupOnlineBattleEvents() {
    NetClient.clearListeners();

    NetClient.on('SKILL_USED', (payload) => {
      this.p1Board = payload.myBoard;
      this.p2Board = payload.enemyBoard;
      this.currentTurn = payload.currentTurn;
      const skillName = payload.skillResult?.skill || 'KỸ NĂNG';
      if (skillName.toUpperCase().includes('SƯƠNG MÙ') || payload.skillResult?.skillType === 'FOG') {
        SoundFX.playSmokeBomb();
        this.playFogDeployFX();
      } else {
        SoundFX.playSkillActivate();
      }

      const byMe = payload.byPlayerIndex === this.playerIndex;
      this.combatLogText.setText(
        byMe
          ? `⚡ Đã kích hoạt kỹ năng [${skillName}]! Hãy thực hiện phát bắn trên Bản đồ Đối phương.`
          : `⚠️ Đối phương vừa kích hoạt kỹ năng Chỉ huy [${skillName}]!`
      );
      this.refreshHUD();
      this.redrawAll();
    });

    NetClient.on('SHOT_RESULT', (payload) => {
      this.p1Board = payload.myBoard;
      this.p2Board = payload.enemyBoard;

      const byMe = payload.shooterIndex === this.playerIndex;
      if (byMe && this.selectedAmmo !== 'STANDARD') {
        this.selectedAmmo = 'STANDARD';
      }

      // Keep viewing the board where the shot landed during impact animation
      this.playShotFeedback(payload.shotResult, () => {
        if (payload.shotResult.gameOver) {
          const isVictory = payload.winnerIndex === this.playerIndex;
          this.scene.start('ResultScene', {
            mode: GAME_MODES.ONLINE_PVP,
            roomCode: this.roomCode,
            playerIndex: this.playerIndex,
            isVictory,
            commanderId: this.getPerspective().myCommander.id,
            winnerLabel: isVictory
              ? 'CHIẾN THẮNG! BẠN ĐÃ ĐÁNH BẠI HẠM ĐỘI ĐỐI PHƯƠNG!'
              : 'THẤT BẠI! HẠM ĐỘI CỦA BẠN ĐÃ BỊ HẠ GỤC!',
            p1Board: this.p1Board,
            p2Board: this.p2Board
          });
          return;
        }

        // After brief delay, update turn so the board smoothly flips between Enemy Map and Own Map
        this.time.delayedCall(450, () => {
          this.currentTurn = payload.currentTurn;
          this.manualPeekOwnBoard = false;
          this.refreshHUD();
          this.redrawAll();
        });
      });
    });

    NetClient.on('ACTION_ERROR', ({ message }) => {
      SoundFX.playExplosion(false);
      this.combatLogText.setText(`❌ ${message}`);
    });

    NetClient.on('OPPONENT_LEFT', ({ message }) => {
      alert(message || 'Đối phương đã rời trận đấu.');
      this.scene.start('MenuScene');
    });
  }

  refreshHUD() {
    const { myBoard, enemyBoard, isMyTurn, viewingEnemyMap, myCommander, enemyCommander } =
      this.getPerspective();

    // Update Turn Banner
    if (isMyTurn) {
      this.turnBannerBg.setStrokeStyle(2.5, 0x4ade80, 1);
      this.turnText.setText(
        this.mode === GAME_MODES.LOCAL_PVP ? `🟢 LƯỢT P${this.currentTurn + 1}` : '🟢 LƯỢT CỦA BẠN'
      );
      this.turnText.setColor('#4ADE80');
      this.turnSubText.setText(
        viewingEnemyMap
          ? 'Đang hiện: Bản đồ Địch (Ngắm bắn)'
          : 'Đang hiện: Bản đồ Nhà'
      );
    } else {
      this.turnBannerBg.setStrokeStyle(2, 0xff6b35, 0.9);
      this.turnText.setText('🛡️ LƯỢT ĐỐI PHƯƠNG');
      this.turnText.setColor('#FF6B35');
      this.turnSubText.setText('Đang hiện: Bản đồ Nhà (Phòng thủ)');
    }

    // Update Allied Commander & Fleet list on Left Panel
    if (this.renderedMyCmdId !== myCommander.id) {
      this.renderedMyCmdId = myCommander.id;
      this.myBadgeContainer.removeAll(true);
      this.myBadgeContainer.add(createCommanderBadge(this, 0, 0, 62, myCommander));
    }
    this.myCmdNameText.setText(myCommander.name.toUpperCase());
    this.myCmdSkillText.setText(`⚡ ${myCommander.skillName}`);
    this.myHpText.setText(`Ô ĐƠN VỊ: ${getRemainingRealCells(myBoard)}/22`);

    if (!this.fleetRowViews || this.fleetRowViews.length !== myBoard.units.length) {
      this.myFleetListContainer.removeAll(true);
      this.fleetRowViews = [];
      myBoard.units.forEach((u, idx) => {
        const ry = 270 + idx * 33;
        const rowBg = this.add.rectangle(136, ry, 224, 28, 0x0b1f38, 0.9);
        rowBg.setStrokeStyle(1, 0x1e3a5f, 0.8);

        const uName = this.add.text(32, ry, '', {
          fontFamily: '"Chakra Petch", sans-serif',
          fontSize: '11.5px',
          fontStyle: '700',
          color: '#E2F1FF'
        }).setOrigin(0, 0.5);

        const uHp = this.add.text(240, ry, '', {
          fontFamily: '"JetBrains Mono", monospace',
          fontSize: '10.5px',
          color: '#4ADE80'
        }).setOrigin(1, 0.5);

        this.myFleetListContainer.add([rowBg, uName, uHp]);
        this.fleetRowViews.push({ rowBg, uName, uHp });
      });
    }

    myBoard.units.forEach((u, idx) => {
      const view = this.fleetRowViews[idx];
      if (!view) return;
      const intact = u.size - u.hitCells.length;
      view.rowBg.setFillStyle(u.isSunk ? 0x2b111b : 0x0b1f38, 0.9);
      view.rowBg.setStrokeStyle(1, u.isSunk ? 0xff2a54 : 0x1e3a5f, 0.8);
      view.uName.setText(`${u.isSunk ? '💀' : '🚢'} ${u.shortName || u.name}`);
      view.uName.setColor(u.isSunk ? '#FF2A54' : u.isDecoy ? '#C77DFF' : '#E2F1FF');
      view.uHp.setText(u.isSunk ? 'ĐÃ CHÌM' : `${intact}/${u.size} ô`);
      view.uHp.setColor(u.isSunk ? '#FF2A54' : '#4ADE80');
    });

    this.peekMapBtn.setDisabled(!isMyTurn);
    this.peekMapBtn.setLabel(
      this.manualPeekOwnBoard
        ? '🎯 QUAY LẠI BẮN ĐỊCH'
        : '👁️ XEM BẢN ĐỒ NHÀ'
    );

    // Update Enemy Commander Info on Right Panel
    if (this.renderedEnCmdId !== enemyCommander.id) {
      this.renderedEnCmdId = enemyCommander.id;
      this.enBadgeContainer.removeAll(true);
      this.enBadgeContainer.add(createCommanderBadge(this, 0, 0, 62, enemyCommander));
    }
    this.enCmdNameText.setText(enemyCommander.name.toUpperCase());
    this.enCmdSkillText.setText(`⚡ ${enemyCommander.skillName}`);
    this.enHpText.setText(`Ô ĐƠN VỊ: ${getRemainingRealCells(enemyBoard)}/22`);

    // Update Bottom Ammo & Skill Buttons (Clean Single-Line Labels)
    this.btnAmmoStandard.setDisabled(!isMyTurn);
    this.btnAmmoStandard.setLabel(
      this.selectedAmmo === 'STANDARD' ? '▶ 🎯 ĐẠN THƯỜNG' : '🎯 ĐẠN THƯỜNG'
    );

    const clusterLeft = myBoard.ammo.CLUSTER || 0;
    this.btnAmmoCluster.setDisabled(!isMyTurn || clusterLeft <= 0);
    this.btnAmmoCluster.setLabel(
      this.selectedAmmo === 'CLUSTER'
        ? `▶ 💥 ĐẠN CHÙM (${clusterLeft})`
        : `💥 ĐẠN CHÙM (${clusterLeft})`
    );

    const ricochetLeft = myBoard.ammo.RICOCHET || 0;
    this.btnAmmoRicochet.setDisabled(!isMyTurn || ricochetLeft <= 0);
    this.btnAmmoRicochet.setLabel(
      this.selectedAmmo === 'RICOCHET'
        ? `▶ ⚡ ĐẠN NẢY (${ricochetLeft})`
        : `⚡ ĐẠN NẢY (${ricochetLeft})`
    );

    if (myCommander.phase === 'DEPLOY' || myBoard.skillUsed) {
      this.btnCommanderSkill.setDisabled(true);
      this.btnCommanderSkill.setLabel(`✔ ${myCommander.skillName.toUpperCase()}`);
    } else {
      this.btnCommanderSkill.setDisabled(!isMyTurn);
      const isAimingSkill = Boolean(this.activeSkillMode);
      this.btnCommanderSkill.setLabel(
        isAimingSkill
          ? `✖ HỦY (${myCommander.skillName.toUpperCase()})`
          : `⚡ ${myCommander.skillName.toUpperCase()}`
      );
    }
  }

  redrawAll() {
    this.frameGraphics.clear();
    this.boardGraphics.clear();
    this.fxGraphics.clear();
    if (this.isoUnitRig?.inner) this.isoUnitRig.inner.removeAll(true);
    if (this.isoUnitRig?.threeStage) this.isoUnitRig.threeStage.clear();

    const { myBoard, enemyBoard, isMyTurn, viewingEnemyMap } = this.getPerspective();
    const themeColor = viewingEnemyMap ? 0xffe66d : 0x4ade80;

    // Draw 2.5D Extruded Ocean Slab & Grid
    drawIsoBoardBase(this.frameGraphics, this.boardSpec, themeColor);

    // CASE A: Viewing ENEMY MAP (On Player's Turn)
    if (viewingEnemyMap) {
      this.mapHeaderTitle.setText('🎯 BẢN ĐỒ ĐỐI PHƯƠNG');
      this.mapHeaderTitle.setColor('#FBBF24');

      const isBlindedByFog = myBoard.fogTurnsRemaining > 0;

      if (!isBlindedByFog) {
        this.setFogState(null);
        const sunkEnemyCells = new Set();
        for (const unit of enemyBoard.units) {
          if (unit.isSunk) {
            drawSunkUnitZone(this.frameGraphics, unit, this.boardSpec);
            for (const c of unit.cells || []) sunkEnemyCells.add(`${c.x},${c.y}`);
          }
        }

        // Draw only SUNK enemy units using 3D models
        renderIsoUnitSprites(
          this,
          this.isoUnitRig,
          enemyBoard.units,
          this.boardSpec,
          {
            onlySunk: true,
            commanderId: enemyBoard.commanderId,
            fallbackGraphics: this.boardGraphics
          }
        );

        // Draw high-contrast Shot Markers & Sonar Beacons (skip cluttered hit markers on already-sunk ships!)
        for (let y = 0; y < GRID_SIZE; y++) {
          for (let x = 0; x < GRID_SIZE; x++) {
            const cell = enemyBoard.cells[y][x];
            const pt = gridToIso(x + 0.5, y + 0.5, this.boardSpec);
            const px = pt.x;
            const py = pt.y;

            if (cell.isShot) {
              if (cell.isHit) {
                if (!sunkEnemyCells.has(`${x},${y}`)) {
                  drawIsoCellDiamond(this.boardGraphics, x, y, this.boardSpec, 0xdc2626, 0.55, 0xfef08a, 0.95, 2, 0.12);
                  this.boardGraphics.fillStyle(0xff4d00, 0.95);
                  this.boardGraphics.fillEllipse(px, py, 16, 10);
                  this.boardGraphics.fillStyle(0xfef08a, 1);
                  this.boardGraphics.fillCircle(px, py, 3.5);
                }
              } else {
                // High-contrast White & Dark-Navy Splash Marker (stands out on blue water)
                this.boardGraphics.fillStyle(0x041020, 0.65);
                this.boardGraphics.fillEllipse(px, py, 16, 9.5);
                this.boardGraphics.lineStyle(2, 0xffffff, 0.92);
                this.boardGraphics.strokeEllipse(px, py, 15, 9);
                this.boardGraphics.fillStyle(0xffffff, 0.95);
                this.boardGraphics.fillCircle(px, py, 3.2);
              }
            } else if (cell.sonarDetected) {
              drawIsoCellDiamond(this.boardGraphics, x, y, this.boardSpec, 0xfacc15, 0.52, 0xdc2626, 1, 2.5, 0.08);
              this.boardGraphics.lineStyle(2.5, 0xfef08a, 0.95);
              this.boardGraphics.lineBetween(px, py, px, py - 22);
              this.boardGraphics.fillStyle(0xdc2626, 1);
              this.boardGraphics.fillCircle(px, py - 22, 4);
            } else if (cell.sonarScanned) {
              drawIsoCellDiamond(this.boardGraphics, x, y, this.boardSpec, 0xffffff, 0.24, 0x041020, 0.5, 1.2, 0.08);
            }
          }
        }
      } else {
        // Viktor Krane's Full Blind Arctic Smoke Fog (100% hides enemy board, grid & units)
        if (this.isoUnitRig?.threeStage) this.isoUnitRig.threeStage.clear();
        this.setFogState('BLIND', myBoard.fogTurnsRemaining);
      }
    } else {
      // CASE B: Viewing MY OWN MAP (During Opponent's Turn OR During EVACUATOR Skill / Manual Peek)
      if (!isMyTurn && enemyBoard.fogTurnsRemaining > 0) {
        this.setFogState('DEFENSE', enemyBoard.fogTurnsRemaining);
      } else {
        this.setFogState(null);
      }
      const headerTxt = !isMyTurn
        ? '🛡️ HẠM ĐỘI CỦA BẠN — ĐỐI PHƯƠNG ĐANG TẤN CÔNG'
        : this.activeSkillMode
          ? '🚁 HẠM ĐỘI CỦA BẠN — CHỌN VỊ TRÍ DI TẢN'
          : '👁️ HẠM ĐỘI CỦA BẠN (CLICK ĐỂ QUAY LẠI)';
      this.mapHeaderTitle.setText(headerTxt);
      this.mapHeaderTitle.setColor('#4ADE80');

      const sunkAlliedCells = new Set();
      for (const unit of myBoard.units) {
        if (unit.isSunk) {
          drawSunkUnitZone(this.frameGraphics, unit, this.boardSpec);
          for (const c of unit.cells || []) sunkAlliedCells.add(`${c.x},${c.y}`);
        }
      }

      // Draw all Allied Units using 3D models
      renderIsoUnitSprites(
        this,
        this.isoUnitRig,
        myBoard.units,
        this.boardSpec,
        {
          commanderId: myBoard.commanderId,
          fallbackGraphics: this.boardGraphics
        }
      );

      // Draw Enemy Shots on Allied 3D Board (skip cluttered fire markers on already-sunk units)
      for (let y = 0; y < GRID_SIZE; y++) {
        for (let x = 0; x < GRID_SIZE; x++) {
          const cell = myBoard.cells[y][x];
          const pt = gridToIso(x + 0.5, y + 0.5, this.boardSpec);
          const px = pt.x;
          const py = pt.y;

          if (cell.isShot) {
            if (cell.isHit) {
              if (!sunkAlliedCells.has(`${x},${y}`)) {
                drawIsoCellDiamond(this.boardGraphics, x, y, this.boardSpec, 0xdc2626, 0.55, 0xfef08a, 0.95, 2, 0.12);
                this.boardGraphics.fillStyle(0xff4d00, 0.95);
                this.boardGraphics.fillEllipse(px, py, 16, 10);
                this.boardGraphics.fillStyle(0xfef08a, 1);
                this.boardGraphics.fillCircle(px, py, 3.5);
              }
            } else {
              this.boardGraphics.fillStyle(0x041020, 0.65);
              this.boardGraphics.fillEllipse(px, py, 16, 9.5);
              this.boardGraphics.lineStyle(2, 0xffffff, 0.9);
              this.boardGraphics.strokeEllipse(px, py, 15, 9);
              this.boardGraphics.fillStyle(0xffffff, 0.95);
              this.boardGraphics.fillCircle(px, py, 3.2);
            }
          }
        }
      }
    }

    this.redrawReticleOnly();
  }

  redrawReticleOnly() {
    this.fxGraphics.clear();
    const { myBoard, enemyBoard, isMyTurn, viewingEnemyMap } = this.getPerspective();

    if (viewingEnemyMap) {
      // Clear Valid (Green) vs Invalid/Already-Shot (Red) Targeting Reticle on Enemy Map
      if (isMyTurn && this.hoverCell && !this.isAnimatingAction) {
        const isSonar = this.activeSkillMode === 'SONAR_AIM';
        const isBlindedByFog = myBoard.fogTurnsRemaining > 0 && !isSonar;

        // When blinded by Viktor Krane's dense Arctic Fog, hide exact cell outline & shot status!
        if (isBlindedByFog) {
          const centerPt = gridToIso(this.hoverCell.x + 0.5, this.hoverCell.y + 0.5, this.boardSpec);
          this.fxGraphics.lineStyle(1.8, 0x94a3b8, 0.45);
          this.fxGraphics.strokeEllipse(centerPt.x, centerPt.y, 54, 30);
          this.fxGraphics.fillStyle(0xcbd5e1, 0.22);
          this.fxGraphics.fillCircle(centerPt.x, centerPt.y, 6);
          return;
        }

        const isArea3x3 =
          isSonar ||
          (this.activeSkillMode === null && this.selectedAmmo === 'CLUSTER');

        const radius = isArea3x3 ? 1 : 0;
        let hasAnyValidTarget = false;

        for (let dy = -radius; dy <= radius; dy++) {
          for (let dx = -radius; dx <= radius; dx++) {
            const cx = this.hoverCell.x + dx;
            const cy = this.hoverCell.y + dy;
            if (cx >= 0 && cx < GRID_SIZE && cy >= 0 && cy < GRID_SIZE) {
              const alreadyShot = Boolean(enemyBoard?.cells?.[cy]?.[cx]?.isShot);
              const canTargetCell = isSonar || !alreadyShot;
              if (canTargetCell) hasAnyValidTarget = true;

              const cellFill = canTargetCell ? 0x22c55e : 0xef4444;
              const cellStroke = canTargetCell ? 0x4ade80 : 0xff2a54;
              drawIsoCellDiamond(
                this.fxGraphics,
                cx,
                cy,
                this.boardSpec,
                cellFill,
                canTargetCell ? 0.34 : 0.42,
                cellStroke,
                1.0,
                2.6,
                0.04
              );

              // Crisp 'X' indicator on invalid (already-shot) cells
              if (!canTargetCell) {
                const p1 = gridToIso(cx + 0.25, cy + 0.25, this.boardSpec);
                const p2 = gridToIso(cx + 0.75, cy + 0.75, this.boardSpec);
                const p3 = gridToIso(cx + 0.75, cy + 0.25, this.boardSpec);
                const p4 = gridToIso(cx + 0.25, cy + 0.75, this.boardSpec);
                this.fxGraphics.lineStyle(2.2, 0xfecdd3, 0.92);
                this.fxGraphics.lineBetween(p1.x, p1.y, p2.x, p2.y);
                this.fxGraphics.lineBetween(p3.x, p3.y, p4.x, p4.y);
              }
            }
          }
        }

        // 3D Vertical Targeting Laser Beam at hover center (Green = Valid, Red = Blocked)
        const centerPt = gridToIso(this.hoverCell.x + 0.5, this.hoverCell.y + 0.5, this.boardSpec);
        const beamCol = hasAnyValidTarget ? 0x4ade80 : 0xff2a54;
        this.fxGraphics.lineStyle(2, beamCol, 0.92);
        this.fxGraphics.lineBetween(centerPt.x, centerPt.y, centerPt.x, centerPt.y - 36);
        this.fxGraphics.fillStyle(beamCol, 1);
        this.fxGraphics.fillCircle(centerPt.x, centerPt.y - 36, 4);
      }
    } else {
      // Draw Evacuator Relocation Ghost Preview in High Contrast
      if (this.activeSkillMode === 'EVAC_PLACE' && this.evacSelectedUnitId && this.hoverCell) {
        const unit = myBoard.units.find((u) => u.id === this.evacSelectedUnitId);
        if (unit) {
          const valid = canPlaceUnit(
            myBoard,
            unit,
            this.hoverCell.x,
            this.hoverCell.y,
            this.evacOrientation,
            { ignoreUnitId: unit.id, forbidShotCells: true }
          );
          const cells = getUnitCells(unit, this.hoverCell.x, this.hoverCell.y, this.evacOrientation);
          const fillCol = valid ? 0x22c55e : 0xef4444;
          const strokeCol = valid ? 0xfef08a : 0xfecdd3;
          for (const pt of cells) {
            if (pt.x >= 0 && pt.x < GRID_SIZE && pt.y >= 0 && pt.y < GRID_SIZE) {
              drawIsoCellDiamond(this.fxGraphics, pt.x, pt.y, this.boardSpec, fillCol, 0.52, strokeCol, 1, 2.5, 0.05);
            }
          }
        }
      }
    }
  }
}
