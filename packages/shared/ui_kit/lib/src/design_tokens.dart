import 'package:flutter/widgets.dart';

/// Colour tokens from `docs/steady_product_overview.md` §10 (Pass 02,
/// "Native Glass"): the dark palette, and the colours drawings keep in light
/// and dark. Screens read `context.steadyColors` instead (#488).
///
/// Pass 02 keeps Pass 01's palette (backgrounds, teal, the metric colours,
/// the status ladder) and adds translucent glass surfaces. The one palette
/// change is [textMuted], raised for WCAG AA contrast.
abstract final class SteadyColors {
  // Backgrounds

  /// Outer canvas, behind the screen.
  static const bgBase = Color(0xFF060807);

  /// Screen background. Glass surfaces are tuned against this colour.
  static const bgScreen = Color(0xFF0A0C0C);

  /// Opaque card/panel fill (Pass 01). Pass 02 cards use [glassFill]; this
  /// stays for surfaces that must not show what's behind them (popovers,
  /// dialogs).
  static const bgCard = Color(0xFF141817);

  /// Small chip/legend fill.
  static const bgChip = Color(0xFF121615);

  /// Message input / coach chat bubble fill.
  static const bgInput = Color(0xFF171C1B);

  /// Secondary button / unselected option fill (opaque).
  static const bgInputAlt = Color(0xFF191E1D);

  /// rgba(255,255,255,0.06): default hairline border.
  static const borderSubtle = Color(0x0FFFFFFF);

  /// rgba(255,255,255,0.08): button/input border.
  static const borderSubtleStrong = Color(0x14FFFFFF);

  // Glass surfaces (Pass 02)

  /// Glass card and tile fill, rgba(255,255,255,0.045). Over [bgScreen] it
  /// composites to about #151717, close to Pass 01's opaque [bgCard].
  static const glassFill = Color.fromRGBO(255, 255, 255, 0.045);

  /// Glass card and tile border, rgba(255,255,255,0.08), 1px.
  static const glassBorder = Color.fromRGBO(255, 255, 255, 0.08);

  /// The 1px inner top highlight on glass cards, rgba(255,255,255,0.06)
  /// (CSS `box-shadow: inset 0 1px 0`). Flutter has no inset shadow, so
  /// paint it as a 1px line inside the top edge.
  static const glassHighlight = Color.fromRGBO(255, 255, 255, 0.06);

  /// Fill for glass controls: the round icon button and the secondary pill
  /// button ("Not tonight"), rgba(255,255,255,0.06).
  static const glassControlFill = Color.fromRGBO(255, 255, 255, 0.06);

  /// Border for glass controls, rgba(255,255,255,0.10).
  static const glassControlBorder = Color.fromRGBO(255, 255, 255, 0.10);

  /// The fill of a box floating over a screen, rgba(28,34,33,0.72), drawn
  /// over a 28px backdrop blur.
  static const floatingFill = Color.fromRGBO(28, 34, 33, 0.72);

  /// Coach card fill: the teal tint at 0.10 ([accentTealTint]`(0.10)`).
  static const coachCardFill = Color.fromRGBO(109, 168, 160, 0.10);

  /// Coach card border: the teal tint at 0.28 ([accentTealTint]`(0.28)`).
  static const coachCardBorder = Color.fromRGBO(109, 168, 160, 0.28);

  // Text

  /// Headlines and primary values. 16.6:1 on [bgScreen].
  static const textPrimary = Color(0xFFE9EDEC);

  /// Body and secondary values. 9.0:1 on [bgScreen].
  static const textSecondary = Color(0xFFA9B2B0);

  /// Descriptions, coach message text. 6.2:1 on [bgScreen].
  static const textTertiary = Color(0xFF8A9391);

  /// Labels and uppercase eyebrows. Pass 02 raised this from Pass 01's
  /// #6A7472 (4.07:1 on [bgScreen], failing WCAG AA for 11–13px text) to
  /// #7E8886: 5.37:1 on [bgScreen], 4.93:1 on a [glassFill] card, 4.91:1 on
  /// [bgCard].
  static const textMuted = Color(0xFF7E8886);

  /// Unlogged/placeholder values. Decorative only: 2.6:1, below AA.
  static const textDisabled = Color(0xFF4E5756);

  // Accent: primary (coach and key actions)

  /// Primary accent: coach, key actions, "logged" status.
  static const accentTeal = Color(0xFF6DA8A0);

  /// Light teal: hover, the date line above the screen title, today's
  /// label, the selected tab.
  static const accentTealHover = Color(0xFF8FC4BC);

  /// rgba(109,168,160, α) at the given [alpha]. Alphas used by the Pass 02
  /// artboards: 0.10 coach card fill, 0.16 selected option fill, 0.18
  /// selected tab fill, 0.20 the screen's top glow, 0.28 coach card border,
  /// 0.65 selected option border, 0.75 today's dashed ring.
  static Color accentTealTint(double alpha) =>
      accentTeal.withValues(alpha: alpha);

  // Accent: metrics (full saturation for logged data, ~35% alpha dimmed
  // variant for future/unlogged days)

  /// Calories eaten (tan/gold).
  static const caloriesEaten = Color(0xFFC2A57B);

  /// [caloriesEaten] at 0.35 alpha.
  static const caloriesEatenDimmed = Color(0x59C2A57B);

  /// Calories burned (mauve).
  static const caloriesBurned = Color(0xFFA98FA8);

  /// [caloriesBurned] at 0.35 alpha.
  static const caloriesBurnedDimmed = Color(0x59A98FA8);

  /// Steps (blue).
  static const steps = Color(0xFF7F9AC2);

  /// [steps] at 0.35 alpha.
  static const stepsDimmed = Color(0x597F9AC2);

  // Accent: macros eaten (#232), beside [caloriesEaten]'s tan. Only ever a
  // swatch next to a written-out label ("Protein 26 g"), so colour is
  // never the only cue, and never a judgement: no targets, no "left", no
  // red or green.

  /// Protein eaten (clay).
  static const protein = Color(0xFFD18F7E);

  /// Carbohydrates eaten (sage).
  static const carbs = Color(0xFFA9B59A);

  /// Fat eaten (butter).
  static const fat = Color(0xFFE3CB8C);

  // Logging status ladder: deliberately single-hue, no red/yellow/green
  // (product non-goal: no shame visuals, see §1 of the product overview).

  /// Logged fully.
  static const statusLogged = Color(0xFF6DA8A0);

  /// Partially logged.
  static const statusPartial = Color(0xFF3E605C);

  /// Skipped.
  static const statusSkipped = Color(0xFF212827);

  // The cairn's boulders (#491). How a day went is a boulder's size and
  // grey, never a color.

  /// A day's boulder.
  static const boulder = Color(0xFF8B9494);

  /// Tonight's boulder once it's answered: a slightly different grey.
  static const boulderTonight = Color(0xFFA7B3B0);

  /// A "Not today" boulder: smaller and darker, still a boulder.
  static const boulderQuiet = Color(0xFF555E5D);

  /// A number on a [boulder].
  static const onBoulder = Color(0xFF07100E);

  // The landscape behind the cairn (#492). The ground is [bgScreen].

  /// The sky, at the top of a screen with a cairn.
  static const sky = Color(0xFF14201F);

  /// The hill between the sky and the ground.
  static const hill = Color(0xFF1B2B29);

  /// Friends' boulders in a group, a stone color a person. Seven, since a
  /// group has at most seven friends: no two ever match.
  static const boulderTints = [
    Color(0xFF7C9C76), // moss
    Color(0xFFB58870), // clay
    Color(0xFF6F90B4), // slate blue
    Color(0xFFB59C5E), // ochre
    Color(0xFF9C84B2), // heather
    Color(0xFFB67E90), // rose
    Color(0xFF659C9E), // blue-green
  ];

  // What light and dark each need their own of (#488).

  /// Behind a dialog: [bgBase] at 0.80.
  static const scrim = Color(0xCC060807);

  /// Behind a sheet from the bottom: black at 0.60.
  static const sheetScrim = Color(0x99000000);

  /// Faint lines and fills are a tint of this.
  static const overlay = Color(0xFFFFFFFF);

  /// Under the tab bar, sheets and banners: black at 0.45.
  static const shadow = Color.fromRGBO(0, 0, 0, 0.45);

  /// Text and buttons that delete something. Not a status: the ladder above
  /// has no red. 5.4:1 on [bgCard].
  static const destructive = Color(0xFFCB7A7A);

  /// The glow at the top of Today: the teal tint at 0.20.
  static const glow = Color.fromRGBO(109, 168, 160, 0.20);

  // Mascot (#176): the tortoise that carries the cairn ("Cairn carrier").
  // Its shell is [accentTeal] and its stones are the icon's three
  // ([caloriesEaten], [caloriesBurned], [steps]); these are the colours it
  // adds. Its eye is [bgBase], with a [textPrimary] catchlight.

  /// The top of the shell's gradient: halfway between [accentTealHover]
  /// and [accentTeal], so the dome is lit from above.
  static const mascotShellLight = Color(0xFF7EB6AE);

  /// The base of the shell's gradient: [accentTeal], slightly deeper.
  static const mascotShellDeep = Color(0xFF5A928A);

  /// The band along the bottom of the shell: a darker teal-grey.
  static const mascotShellRim = Color(0xFF4B726D);

  /// The soft highlight on the upper left of the shell, white at 0.20.
  static const mascotShellHighlight = Color.fromRGBO(255, 255, 255, 0.20);

  /// Head and tail: sage.
  static const mascotSage = Color(0xFFA9B59A);

  /// The smile: a darker sage, drawn on [mascotSage].
  static const mascotSageDeep = Color(0xFF6B7860);

  /// His wider smile when he's happy (#517): darker, so it carries.
  static const mascotSmile = Color(0xFF4F5B46);

  /// His cheeks when he's happy: pink at 0.75, drawn on [mascotSage].
  static const mascotCheek = Color(0xBFD99A9A);

  /// The inside of his mouth when he yawns (#518).
  static const mascotYawn = Color(0xFF5E4A4A);

  /// His thought bubble (#519), and the dots in it.
  static const mascotThought = Color(0xFFC7D3E4);

  /// See [mascotThought].
  static const mascotThoughtDot = Color(0xFF4E6A94);

  /// His neck when it's stretched out (#520): between the head and the legs.
  static const mascotNeck = Color(0xFF9DAA8D);

  /// Legs: a darker olive-sage, so they read as under the shell.
  static const mascotOliveSage = Color(0xFF8E9C78);

  /// His front, seen when he faces you (meditating): a pale sage.
  static const mascotBelly = Color(0xFFC8D0B8);

  /// A lighter [steps] blue, for the lit side of the breathing box.
  static const mascotBlueLight = Color(0xFFA3B9DA);

  /// A deeper [steps] blue, for the ends of the cartoon dumbbell.
  static const mascotBlueDeep = Color(0xFF57709A);

  /// The ground shadow under the tortoise, black at 0.45.
  static const mascotShadow = Color.fromRGBO(0, 0, 0, 0.45);

  // --- Charles's stickers (#472) ---
  //
  // What the stickers add to the mascot's colours. For the drawings only,
  // never for text or a status.

  /// The die-cut edge, snow, and white things in a sticker.
  static const stickerWhite = Color(0xFFF3F6F5);

  /// Hearts, blankets and his cheeks: a dusty pink.
  static const stickerPink = Color(0xFFD99A9A);

  /// The checks on a pink blanket.
  static const stickerPinkLight = Color(0xFFF1D3D0);

  /// A line drawn on [stickerPink].
  static const stickerPinkDeep = Color(0xFF9C6262);

  /// Headbands, trainers and a cape: a soft coral.
  static const stickerCoral = Color(0xFFD98A74);

  /// Stars, the sun and a party hat's top.
  static const stickerYellow = Color(0xFFEBCB7A);

  /// The shaded side of something [stickerYellow].
  static const stickerYellowDeep = Color(0xFFD9B45C);

  /// The beach, popcorn and a snail.
  static const stickerSand = Color(0xFFE3CB8C);

  /// Leaves.
  static const stickerLeaf = Color(0xFF8DB878);

  /// A leaf that catches the light.
  static const stickerLeafLight = Color(0xFFA3CB8D);

  /// Stems, and the darker leaves.
  static const stickerStem = Color(0xFF7FA36B);

  /// Umbrella and flag poles.
  static const stickerPole = Color(0xFFD8C7A3);

  /// Logs, handles and reading glasses.
  static const stickerWood = Color(0xFF8A6243);

  /// The cat.
  static const stickerCat = Color(0xFFD9A066);

  /// The cat's stripes.
  static const stickerCatStripe = Color(0xFFB57F48);

  /// A campfire, a carrot nose and a beak.
  static const stickerFlame = Color(0xFFE0975A);

  /// Barbells, string and steam.
  static const stickerMetal = Color(0xFFC9D3D1);

  /// Bubbles, wind and glass.
  static const stickerIce = Color(0xFFC9DCF0);

  /// A friend's blue shell, lit from above; [steps] in the middle.
  static const stickerBlueShellLight = Color(0xFF9DB4D6);

  /// The base of the blue shell.
  static const stickerBlueShellDeep = Color(0xFF64809F);

  /// The band under the blue shell.
  static const stickerBlueShellRim = Color(0xFF536C8C);

  /// A friend's purple shell, lit from above; [caloriesBurned] in the middle.
  static const stickerPurpleShellLight = Color(0xFFC0A8BF);

  /// The base of the purple shell.
  static const stickerPurpleShellDeep = Color(0xFF86708A);

  /// The band under the purple shell.
  static const stickerPurpleShellRim = Color(0xFF705C73);

  /// A friend's tan shell, lit from above; [caloriesEaten] in the middle.
  static const stickerTanShellLight = Color(0xFFD6BC95);

  /// The base of the tan shell.
  static const stickerTanShellDeep = Color(0xFF9E845D);

  /// The band under the tan shell.
  static const stickerTanShellRim = Color(0xFF86704E);

  // --- Workouts (the workout week, #294) ---

  /// A workout Apple Health recorded: the stones on Today's workout card and
  /// the pills on the Week tab. The mascot's olive-sage, so it sits with the
  /// tortoise and apart from the metric colours.
  static const workout = mascotOliveSage;

  /// [workout] at about 35% alpha, for a planned day with nothing on it. A
  /// quiet outline, never a warning colour: an empty day is not "missed".
  static const workoutDimmed = Color(0x598E9C78);
}

/// Type scale from §10 (Pass 02).
abstract final class SteadyType {
  /// SF Pro Text, Apple's system font (Pass 02 is set in it, like the
  /// artboards). Flutter's engine maps this name to the system font on iOS
  /// and macOS; elsewhere it falls back to the platform default. Named
  /// explicitly so the font can't change if the theme's default does.
  static const fontFamily = 'CupertinoSystemText';

  /// SF Pro Display, the system font's cut for large sizes. Apple switches
  /// to it at about 20pt; the engine's name for it is used for the screen
  /// title.
  static const displayFontFamily = 'CupertinoSystemDisplay';

  /// Used if neither family name resolves.
  static const fontFamilyFallback = <String>[
    '-apple-system',
    'SF Pro Text',
    'system-ui',
  ];

  /// Screen title: 34px, weight 700, tracking -0.8px, line height 1.05.
  static const headline = TextStyle(
    fontFamily: displayFontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 34,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.8,
    height: 1.05,
    color: SteadyColors.textPrimary,
  );

  /// Card title: 20px, weight 600, tracking -0.3px.
  static const cardTitle = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
    color: SteadyColors.textPrimary,
  );

  /// Metric value (the big number on a metric tile, the week headline):
  /// 21px, weight 600, tracking -0.4px, tabular figures so digits line up
  /// and don't shift as values change.
  static const metricValue = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 21,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.4,
    fontFeatures: [FontFeature.tabularFigures()],
    color: SteadyColors.textPrimary,
  );

  /// Body: 15px, line height 1.5.
  static const body = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 15,
    height: 1.5,
    color: SteadyColors.textSecondary,
  );

  /// Eyebrow above a card title: 11px, weight 600, tracking 0.12em
  /// (1.32px), [SteadyColors.textMuted]. The spec sets eyebrows in
  /// uppercase; `TextStyle` has no text-transform, so uppercase the string
  /// at the call site.
  static const eyebrow = TextStyle(
    fontFamily: fontFamily,
    fontFamilyFallback: fontFamilyFallback,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.32,
    color: SteadyColors.textMuted,
  );

  /// Pass 01's name for [eyebrow]; same style. Kept so existing callers
  /// compile. Prefer [eyebrow] in new code.
  static const TextStyle label = eyebrow;
}

/// Corner sizes (#490): every corner is [xs], [sm], [md] or [lg], so 4, 8,
/// 16 or 32. The names below say which one a surface uses.
///
/// Never write a corner as a number in a screen: `app/test/corner_scale_test.dart`
/// fails on one. A corner inside another corner is a step smaller, so a
/// [tile] sits inside a [card]. Circles, and shapes drawn by hand (stones,
/// Charles), aren't on the scale.
abstract final class SteadyRadii {
  /// 4px: small marks, chart bars and check boxes.
  static const xs = 4.0;

  /// 8px: small labels and cells.
  static const sm = 8.0;

  /// 16px: tiles and boxes inside a card.
  static const md = 16.0;

  /// 32px: cards, and the ends of anything up to 64px tall.
  static const lg = 32.0;

  /// Glass cards and dialogs.
  static const double card = lg;

  /// Metric tiles (the three-across grid) and other boxes inside a card.
  static const double tile = md;

  /// Check-in option buttons.
  static const double option = md;

  /// Text fields that take several lines. One-line fields are pills.
  static const double textArea = md;

  /// Pill buttons and chips: a full pill up to 64px tall.
  static const double pill = lg;

  /// Small marks (legend swatches).
  static const double indicator = xs;

  /// Chat bubbles: the small corner is the bottom left, on the side an
  /// incoming bubble (the coach's, aligned left) hangs from.
  static const chatBubble = BorderRadius.only(
    topLeft: Radius.circular(md),
    topRight: Radius.circular(md),
    bottomRight: Radius.circular(md),
    bottomLeft: Radius.circular(sm),
  );

  /// [chatBubble] mirrored, for outgoing messages (the person's, aligned
  /// right): the small corner is the bottom right.
  static const chatBubbleMirrored = BorderRadius.only(
    topLeft: Radius.circular(md),
    topRight: Radius.circular(md),
    bottomRight: Radius.circular(sm),
    bottomLeft: Radius.circular(md),
  );
}

/// How wide a status dot is: 5px. A size, not a corner.
const steadyDotSize = 5.0;
