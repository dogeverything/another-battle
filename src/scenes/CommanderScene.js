import Phaser from 'phaser';
import { GAME_MODES, COMMANDER_LIST, COMMANDERS } from '../shared/constants.js';
import {
  createRadarBackground,
  createTacticalButton,
  createCommanderBadge,
  CIC_THEME
} from '../utils/RadarRenderer.js';
import { SoundFX } from '../utils/SoundSynthesizer.js';
import { NetClient } from '../network/NetworkManager.js';

/**
 * TASK-06 / TASK-13: Simplified Modern Naval CIC Commander Selection Scene
 * - Character Cards: Clean Portrait + Name only
 * - Bottom Panel: Selected Commander's Skill + Skill Description + Confirm Button
 */
export class CommanderScene extends Phaser.Scene {
  constructor() {
    super('CommanderScene');
  }

  init(data) {
    this.mode = data.mode || GAME_MODES.PVE_AI;
    this.roomCode = data.roomCode || null;
    this.playerIndex = data.playerIndex ?? 0;
    this.SelectingPlayer = data.selectingPlayer || 1; // 1 or 2 (for LOCAL_PVP)
    this.p1CommanderId = data.p1CommanderId || null;
    this.selectedCommanderId = COMMANDER_LIST[0].id;
  }

  create() {
    const { width } = this.scale;
    createRadarBackground(this);

    const headerLabel =
      this.mode === GAME_MODES.LOCAL_PVP
        ? `CHỌN CHỈ HUY — NGƯỜI CHƠI ${this.SelectingPlayer}`
        : `CHỌN CHỈ HUY HẠM ĐỘI ${this.roomCode ? `// PHÒNG ${this.roomCode}` : ''}`;

    this.add.text(28, 16, `⚓ ${headerLabel}`, {
      fontFamily: '"JetBrains Mono", monospace',
      fontSize: '14px',
      fontStyle: '700',
      color: '#2DD4BF'
    });

    createTacticalButton(
      this,
      width - 96,
      27,
      142,
      34,
      '◄ THOÁT',
      () => {
        if (this.mode === GAME_MODES.ONLINE_PVP) {
          NetClient.clearListeners();
          NetClient.disconnect();
        }
        this.scene.start('MenuScene');
      },
      { primaryColor: 0x64748b, fontSize: '12px' }
    );

    this.add.text(width / 2, 96, 'CHỌN CHỈ HUY HẠM ĐỘI', {
      fontFamily: '"Chakra Petch", sans-serif',
      fontSize: '26px',
      fontStyle: '700',
      color: '#E2EDF8'
    }).setOrigin(0.5);

    // 5 Minimal Commander Cards (Portrait + Name only)
    this.cardObjects = [];
    const startX = width / 2 - 460;
    const spacing = 230;
    const cardY = 290;

    COMMANDER_LIST.forEach((cmd, idx) => {
      const cx = startX + idx * spacing;
      const container = this.add.container(cx, cardY);

      const bg = this.add.rectangle(0, 0, 208, 268, CIC_THEME.panelFill, 0.94);
      bg.setStrokeStyle(1.5, CIC_THEME.steelBorder, 0.9);
      bg.setInteractive({ useHandCursor: true });

      // Top accent strip
      const topBar = this.add.rectangle(0, -132, 208, 4, cmd.hexColor, 0.9);

      // Large crisp Commander Portrait
      const portrait = createCommanderBadge(this, 0, -24, 164, cmd);

      // Clean Commander Name only
      const nameTxt = this.add.text(0, 96, cmd.name.toUpperCase(), {
        fontFamily: '"Chakra Petch", sans-serif',
        fontSize: '18px',
        fontStyle: '700',
        color: '#E2EDF8'
      }).setOrigin(0.5);

      container.add([bg, topBar, portrait, nameTxt]);

      bg.on('pointerover', () => {
        if (this.selectedCommanderId !== cmd.id) {
          bg.setFillStyle(CIC_THEME.panelHover, 0.96);
          bg.setStrokeStyle(1.8, cmd.hexColor, 0.85);
        }
      });

      bg.on('pointerout', () => {
        if (this.selectedCommanderId !== cmd.id) {
          bg.setFillStyle(CIC_THEME.panelFill, 0.94);
          bg.setStrokeStyle(1.5, CIC_THEME.steelBorder, 0.9);
        }
      });

      bg.on('pointerdown', () => {
        SoundFX.playClick(720);
        SoundFX.playCommanderVoice(cmd.id, 'select');
        this.selectCommander(cmd.id);
      });

      this.cardObjects.push({ id: cmd.id, container, bg, nameTxt, cmd });
    });

    // Bottom Skill & Description Panel (Clean Modern Naval CIC Layout)
    const panelX = width / 2 - 150;
    const panelY = 562;
    this.detailPanelBg = this.add.rectangle(panelX, panelY, 830, 134, CIC_THEME.panelFill, 0.95);
    this.detailPanelBg.setStrokeStyle(1.5, CIC_THEME.steelBorder, 0.95);

    this.detailAccentBar = this.add.rectangle(panelX - 413, panelY, 4, 134, CIC_THEME.teal, 0.95);

    this.detailSkillLabel = this.add.text(panelX - 384, panelY - 40, '', {
      fontFamily: '"Chakra Petch", sans-serif',
      fontSize: '22px',
      fontStyle: '700',
      color: '#2DD4BF'
    }).setOrigin(0, 0.5);

    this.detailPhaseTag = this.add.text(panelX + 390, panelY - 40, '', {
      fontFamily: '"JetBrains Mono", monospace',
      fontSize: '12px',
      fontStyle: '700',
      color: '#FBBF24'
    }).setOrigin(1, 0.5);

    this.detailDescText = this.add.text(panelX - 384, panelY + 14, '', {
      fontFamily: '"Chakra Petch", sans-serif',
      fontSize: '16px',
      color: '#E2EDF8',
      lineSpacing: 6,
      wordWrap: { width: 770 }
    }).setOrigin(0, 0.5);

    // Confirm Button on Right
    createTacticalButton(
      this,
      width - 178,
      panelY,
      268,
      68,
      '✔ XÁC NHẬN',
      () => this.confirmSelection(),
      {
        primaryColor: CIC_THEME.teal,
        fontSize: '20px'
      }
    );

    this.selectCommander(this.selectedCommanderId);
  }

  selectCommander(commanderId) {
    this.selectedCommanderId = commanderId;
    const chosen = COMMANDERS[commanderId];

    this.cardObjects.forEach((item) => {
      const isSelected = item.id === commanderId;
      if (isSelected) {
        item.bg.setFillStyle(0x132b47, 1);
        item.bg.setStrokeStyle(2.5, 0xf59e0b, 1);
        item.nameTxt.setColor('#FBBF24');
        item.container.setScale(1.05);
      } else {
        item.bg.setFillStyle(CIC_THEME.panelFill, 0.94);
        item.bg.setStrokeStyle(1.5, CIC_THEME.steelBorder, 0.9);
        item.nameTxt.setColor('#E2EDF8');
        item.container.setScale(1.0);
      }
    });

    this.detailAccentBar.setFillStyle(chosen.hexColor, 0.95);
    this.detailSkillLabel.setText(`⚡ KỸ NĂNG: ${chosen.skillName.toUpperCase()}`);
    this.detailSkillLabel.setColor(chosen.accentColor);
    this.detailPhaseTag.setText(`[ ${chosen.phaseLabel.toUpperCase()} ]`);
    this.detailDescText.setText(chosen.description);
  }

  confirmSelection() {
    SoundFX.stopCommanderVoice();
    SoundFX.playSkillActivate();

    if (this.mode === GAME_MODES.LOCAL_PVP && this.SelectingPlayer === 1) {
      this.scene.restart({
        mode: GAME_MODES.LOCAL_PVP,
        selectingPlayer: 2,
        p1CommanderId: this.selectedCommanderId
      });
      return;
    }

    if (this.mode === GAME_MODES.LOCAL_PVP && this.SelectingPlayer === 2) {
      this.scene.start('DeployScene', {
        mode: GAME_MODES.LOCAL_PVP,
        deployingPlayer: 1,
        p1CommanderId: this.p1CommanderId,
        p2CommanderId: this.selectedCommanderId
      });
      return;
    }

    if (this.mode === GAME_MODES.ONLINE_PVP) {
      NetClient.send('SELECT_COMMANDER', {
        commanderId: this.selectedCommanderId
      });
      this.scene.start('DeployScene', {
        mode: GAME_MODES.ONLINE_PVP,
        roomCode: this.roomCode,
        playerIndex: this.playerIndex,
        p1CommanderId: this.selectedCommanderId
      });
      return;
    }

    // PVE_AI mode
    this.scene.start('DeployScene', {
      mode: GAME_MODES.PVE_AI,
      p1CommanderId: this.selectedCommanderId
    });
  }
}
