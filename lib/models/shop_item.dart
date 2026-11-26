import 'package:flutter/material.dart';

enum ShopCategory { ink, paper, stroke, more }

class ShopItem {
  final String id;
  final String name;
  final String description;
  final int price;
  final ShopCategory category;
  final List<Color> colors;

  const ShopItem(
    this.id,
    this.name,
    this.description,
    this.price,
    this.category,
    this.colors,
  );
}

// IDs are recovered from the AAB. The screenshots establish the visible names;
// prices not visible in the supplied screenshots are reconstructed defaults.
const shopCatalog = [
  ShopItem(
    'theme_mint',
    'Navy page',
    'Cream paper, navy ink.',
    180,
    ShopCategory.ink,
    [Color(0xFFD5DCE0), Color(0xFF1B3D70), Color(0xFFBE7773)],
  ),
  ShopItem(
    'theme_peach',
    'Sage wash',
    'Quiet green paper.',
    200,
    ShopCategory.ink,
    [Color(0xFFE1ECE6), Color(0xFF54816A), Color(0xFFB7B398)],
  ),
  ShopItem(
    'theme_dusk',
    'Coral dusk',
    'Warm evening ink.',
    220,
    ShopCategory.ink,
    [Color(0xFFFBE6DE), Color(0xFFE58072), Color(0xFF35435F)],
  ),
  ShopItem(
    'theme_default',
    'Charcoal page',
    'Soft charcoal marks.',
    0,
    ShopCategory.ink,
    [Color(0xFFFFD1BB), Color(0xFFFF8B57)],
  ),
  ShopItem(
    'bg_soft',
    'Soft wash',
    'A light ink wash.',
    140,
    ShopCategory.paper,
    [Color(0xFFF9F3EB), Color(0xFFDBD9D3)],
  ),
  ShopItem(
    'bg_grid',
    'Day Grid',
    'Faint notebook lines.',
    160,
    ShopCategory.paper,
    [Color(0xFFFFFAF4), Color(0xFFD8D1C6)],
  ),
  ShopItem(
    'bg_dusk',
    'Warm wash',
    'A little warmth on the page.',
    180,
    ShopCategory.paper,
    [Color(0xFFF4D8C9), Color(0xFFEFB4A5)],
  ),
  ShopItem(
    'skin_soft',
    'Soft stroke',
    'A softer line for your days.',
    120,
    ShopCategory.stroke,
    [Color(0xFFD3DAE3), Color(0xFF8295B1)],
  ),
  ShopItem(
    'skin_sharp',
    'Sharp stroke',
    'A crisp, confident line.',
    150,
    ShopCategory.stroke,
    [Color(0xFFD8D8D3), Color(0xFF30332F)],
  ),
  ShopItem(
    'skin_glow',
    'Glow stroke',
    'A little light along the line.',
    180,
    ShopCategory.stroke,
    [Color(0xFFEADCC8), Color(0xFFE8B76A)],
  ),
  ShopItem(
    'feat_longer_line',
    'Longer lines',
    'Room for 90 characters.',
    220,
    ShopCategory.more,
    [Color(0xFFB0C0DA), Color(0xFF1C3D70)],
  ),
  ShopItem(
    'feat_mood_plus',
    'Moods+',
    'More colors for the way you feel.',
    180,
    ShopCategory.more,
    [Color(0xFFB7D1BE), Color(0xFFE78072)],
  ),
  ShopItem(
    'feat_replay_plus',
    'Replay+',
    'Choose your pace. Take your time.',
    200,
    ShopCategory.more,
    [Color(0xFFCEBDDF), Color(0xFF6474A2)],
  ),
  ShopItem(
    'feat_export',
    'Export',
    'Copy every sentence in the year.',
    160,
    ShopCategory.more,
    [Color(0xFFD8D6C9), Color(0xFF788270)],
  ),
  ShopItem(
    'feat_double_coins',
    'Double stars',
    'Writing rewards pay twice.',
    450,
    ShopCategory.more,
    [Color(0xFFFFDAA0), Color(0xFFD69F14)],
  ),
  ShopItem(
    'remove_ads',
    'Remove ads',
    'A quieter page. Hide shop prompts.',
    500,
    ShopCategory.more,
    [Color(0xFFE7DCD0), Color(0xFFA5978A)],
  ),
];

ShopItem? shopItem(String id) {
  for (final item in shopCatalog) {
    if (item.id == id) return item;
  }
  return null;
}
