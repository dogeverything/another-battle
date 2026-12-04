import Phaser from 'phaser';
import { GAME_MODES, COMMANDER_LIST } from '../shared/constants.js';
import {
  createRadarBackground,
  createTacticalButton,
  createCommanderBadge
} from '../utils/RadarRenderer.js';
import { SoundFX } from '../utils/SoundSynthesizer.js';

export class MenuScene extends Phaser.Scene {
  constructor() {
    super('MenuScene');
  }

  create() {
    const { width, height } = this.scale;
    createRadarBackground(this);

    // Rotating Radar Sweep line in background
    this.sweepLine = this.add.graphics();
    this.sweepAngle = 0;

    // Top Header
    this.add.text(28, 16, '⚓ HỆ THỐNG TÁC CHIẾN HẢI QUÂN // ANOTHER BATTLE v1.0', {
      fontFamily: '"JetBrains Mono", monospace',
      fontSize: '13px',
      color: '#00F5D4'
    });

    // Audio Mute Toggle
    const muteBtn = this.add.text(width - 28, 16, SoundFX.muted ? '🔇 ÂM THANH: TẮT' : '🔊 ÂM THANH: BẬT', {
      fontFamily: '"JetBrains Mono", monospace',
      fontSize: '13px',
      color: '#FFE66D'
    }).setOrigin(1, 0).setInteractive({ useHandCursor: true });

    muteBtn.on('pointerdown', () => {
      const muted = SoundFX.toggleMute();
      muteBtn.setText(muted ? '🔇 ÂM THANH: TẮT' : '🔊 ÂM THANH: BẬT');
    });

    // Main Title Banner (Modern Naval CIC Chamfered Header)
    const bannerG = this.add.graphics();
    const bx = width / 2;
    const by = 138;
    const bw = 780;
    const bh = 114;
    const cut = 14;
    const pts = [
      { x: bx - bw / 2 + cut, y: by - bh / 2 },
      { x: bx + bw / 2, y: by - bh / 2 },
      { x: bx + bw / 2, y: by + bh / 2 - cut },
      { x: bx + bw / 2 - cut, y: by + bh / 2 },
      { x: bx - bw / 2, y: by + bh / 2 },
      { x: bx - bw / 2, y: by - bh / 2 + cut }
    ];
    bannerG.fillStyle(0x0b1728, 0.92);
    bannerG.fillPoints(pts, true);
    bannerG.lineStyle(1.5, 0x26415e, 0.95);
    bannerG.strokePoints(pts, true);
    bannerG.fillStyle(0x2dd4bf, 0.9);
    bannerG.fillRect(bx - bw / 2 + 2, by - bh / 2 + cut + 2, 4, bh - cut - 4);
    bannerG.fillStyle(0xf59e0b, 0.9);
    bannerG.fillRect(bx + bw / 2 - 6, by - bh / 2 + 4, 4, bh - cut - 6);

    this.add.text(width / 2, 118, 'ANOTHER BATTLE', {
      fontFamily: '"Chakra Petch", sans-serif',
      fontSize: '48px',
      fontStyle: '700',
      color: '#E2EDF8',
      stroke: '#040B16',
      strokeThickness: 6
    }).setOrigin(0.5);

    this.add.text(width / 2, 166, 'MODERN NAVAL CIC • 22 Ô ĐƠN VỊ • 3 LOẠI ĐẠN • 5 CHỈ HUY QUỐC GIA', {
      fontFamily: '"JetBrains Mono", monospace',
      fontSize: '12.5px',
      color: '#2DD4BF'
    }).setOrigin(0.5);

    // 3 Game Mode Buttons (Center Column — Clean, No Redundant Subtitles)
    createTacticalButton(
      this,
      width / 2,
      262,
      440,
      54,
      '🌐 ĐẤU TRỰC TUYẾN (ONLINE PVP)',
      () => {
        this.scene.start('LobbyScene');
      },
      {
        primaryColor: 0x2dd4bf,
        fontSize: '17px'
      }
    );

    createTacticalButton(
      this,
      width / 2,
      332,
      440,
      54,
      '⚔️ ĐẤU 2 NGƯỜI CÙNG MÁY (LOCAL PVP)',
      () => {
        this.scene.start('CommanderScene', {
          mode: GAME_MODES.LOCAL_PVP
        });
      },
      {
        primaryColor: 0x38bdf8,
        fontSize: '17px'
      }
    );

    createTacticalButton(
      this,
      width / 2,
      402,
      440,
      54,
      '🤖 ĐẤU VỚI AI (PVE)',
      () => {
        this.scene.start('CommanderScene', {
          mode: GAME_MODES.PVE_AI
        });
      },
      {
        primaryColor: 0xf59e0b,
        fontSize: '17px'
      }
    );

    // Commander Roster Showcase Strip at Bottom
    this.add.text(width / 2, 488, 'CHỈ HUY HẠM ĐỘI', {
      fontFamily: '"Chakra Petch", sans-serif',
      fontSize: '14px',
      fontStyle: '700',
      color: '#7DD3FC'
    }).setOrigin(0.5);

    const startX = width / 2 - 440;
    const spacing = 220;

    COMMANDER_LIST.forEach((cmd, idx) => {
      const cx = startX + idx * spacing;
      const cy = 588;

      const card = this.add.rectangle(cx, cy, 204, 140, 0x0b1728, 0.92);
      card.setStrokeStyle(1.5, cmd.hexColor, 0.75);

      createCommanderBadge(this, cx, cy - 26, 66, cmd);

      this.add.text(cx, cy + 24, cmd.name.toUpperCase(), {
        fontFamily: '"Chakra Petch", sans-serif',
        fontSize: '14.5px',
        fontStyle: '700',
        color: '#FFFFFF'
      }).setOrigin(0.5);

      this.add.text(cx, cy + 46, cmd.skillName, {
        fontFamily: '"JetBrains Mono", monospace',
        fontSize: '11.5px',
        fontStyle: '700',
        color: cmd.accentColor
      }).setOrigin(0.5);
    });
  }

  update(_, delta) {
    this.sweepAngle += (delta / 1000) * 0.8;
    const { width, height } = this.scale;
    const cx = width / 2;
    const cy = height / 2;
    const tx = cx + Math.cos(this.sweepAngle) * 500;
    const ty = cy + Math.sin(this.sweepAngle) * 500;

    this.sweepLine.clear();
    this.sweepLine.lineStyle(2, 0x00f5d4, 0.14);
    this.sweepLine.lineBetween(cx, cy, tx, ty);
  }
}

