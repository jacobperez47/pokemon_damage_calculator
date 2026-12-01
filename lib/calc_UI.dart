import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pokemon_damage_calculator/Pokemon%20Components/BattleModifiers.dart';
import 'package:pokemon_damage_calculator/Pokemon%20Components/Moves.dart';
import 'package:pokemon_damage_calculator/Pokemon%20Components/Pokemon.dart';
import 'package:pokemon_damage_calculator/Pokemon%20Components/PokemonForm.dart';
import 'package:pokemon_damage_calculator/Pokemon%20Components/Types.dart';
import 'package:pokemon_damage_calculator/Pokemon%20Components/DamageCalculator.dart';

import 'data/pokemon_catalog.dart';
import 'widgets/base_stat_chart.dart';

class CalcUI extends StatefulWidget {
  const CalcUI({super.key});

  @override
  State<CalcUI> createState() => _CalcUIState();
} //end of CalcUI

class _CalcUIState extends State<CalcUI> {
  late Pokemon attacker;
  late Pokemon defender;

  //colors from the mockup
  static const Color _bg = Color(0xFFFBF0BE);
  static const Color _pill = Color(0xFFCBD2DC);
  static const Color _blue = Color(0xFF8FBCF0);

  //stat labels
  static const _stats = PokemonFormSnapshot.statKeys;

  //type 1/type 2 options
  final List<String> _types = [
    'Normal',
    'Fire',
    'Water',
    'Electric',
    'Grass',
    'Ice',
    'Fighting',
    'Poison',
    'Ground',
    'Flying',
    'Psychic',
    'Bug',
    'Rock',
    'Ghost',
    'Dragon',
    'Dark',
    'Steel',
    'Fairy',
  ]; //end of _types

  final Map<String, List<String>> _natures = {
    'Hardy': [],
    'Lonely': ['Atk', 'DEF'],
    'Brave': ['Atk', 'SPD'],
    'Adamant': ['Atk', 'SPA'],
    'Naughty': ['Atk', 'SDEF'],
    'Bold': ['DEF', 'Atk'],
    'Docile': [],
    'Relaxed': ['DEF', 'SPD'],
    'Impish': ['DEF', 'SPA'],
    'Lax': ['DEF', 'SDEF'],
    'Timid': ['SPD', 'Atk'],
    'Hasty': ['SPD', 'DEF'],
    'Serious': [],
    'Jolly': ['SPD', 'SPA'],
    'Naive': ['SPD', 'SDEF'],
    'Modest': ['SPA', 'Atk'],
    'Mild': ['SPA', 'DEF'],
    'Quiet': ['SPA', 'SPD'],
    'Bashful': [],
    'Rash': ['SPA', 'SDEF'],
    'Calm': ['SDEF', 'Atk'],
    'Gentle': ['SDEF', 'DEF'],
    'Sassy': ['SDEF', 'SPD'],
    'Careful': ['SDEF', 'SPA'],
    'Quirky': [],
  }; //end of _natures

  //weather labels
  final List<String> _weathers = ['None', 'Sun', 'Rain', 'Sand', 'Snow'];

  //terrain labels
  final List<String> _terrains = [
    'None',
    'Electric',
    'Grassy',
    'Misty',
    'Psychic',
  ];

  //toggle state
  bool _isAttacking = true;

  //selected dropdown values
  String? _type1, _type2, _nature, weather, terrain, _moveType, ability, item;
  String? _moveCategory; //Physical or Special
  bool _showBars = false;
  late Future<PokemonCatalog> _catalog;
  final _searchQueries = <PokemonFormSnapshot, String>{};
  List<int>? _damageRange;
  List<double>? _percentRange;
  String? _calculationError;

  //move category labels
  final List<String> _moveCategories = ['Physical', 'Special'];

  //controllers for the input boxes
  late final Map<String, TextEditingController> _baseControllers;
  late final Map<String, TextEditingController> _evControllers;
  late final Map<String, TextEditingController> _ivControllers;
  late final Map<String, TextEditingController> _finalControllers;
  final _levelController = TextEditingController();
  final TextEditingController _powerController = TextEditingController();

  // *
  // saved inputs for attacking and defending pokemon to keep the data
  final PokemonFormSnapshot _attackerSnapshot = PokemonFormSnapshot();
  final PokemonFormSnapshot _defenderSnapshot = PokemonFormSnapshot();

  // the pokemon and move objects are filled from user input
  Moves usedMove = Moves(
    'tackle',
    power: 40,
    type: Types.normal,
    isSpecial: false,
  );

  PokemonFormSnapshot get _activeSnapshot =>
      _isAttacking ? _attackerSnapshot : _defenderSnapshot;

  void _syncInputsToModels() {
    final snap = _activeSnapshot;
    snap.type1 = _type1;
    snap.type2 = _type2;
    snap.nature = _nature;
    snap.level = int.tryParse(_levelController.text) ?? snap.level;
    snap.ability = ability;
    snap.item = item;

    for (final stat in _stats) {
      snap.baseText[stat] = _baseControllers[stat]!.text;
      snap.evText[stat] = _evControllers[stat]!.text;
      snap.ivText[stat] = _ivControllers[stat]!.text;
    }

    // fill the actual attacker, defender, and usedMove models
    attacker = _attackerSnapshot.toPokemon();
    defender = _defenderSnapshot.toPokemon();
    usedMove = Moves(
      'Move',
      power: int.tryParse(_powerController.text.trim()) ?? 0,
      type: Types.values.firstWhere(
            (t) => t.name.toLowerCase() == (_moveType ?? 'normal').toLowerCase(),
        orElse: () => Types.normal,
      ),
      isSpecial: _moveCategory == 'Special',
    );

    // auto fill read-only 'final stats' boxes live
    final finals = snap.calculateFinalStats();
    for (int i = 0; i < _stats.length; i++) {
      _finalControllers[_stats[i]]!.text = finals[i].toString();
    }
  }

  void _loadActiveSide() {
    final snap = _activeSnapshot;
    _type1 = snap.type1;
    _type2 = snap.type2;
    _nature = snap.nature;
    _levelController.text = snap.level.toString();
    ability = snap.ability;
    item = snap.item;
    for (final stat in _stats) {
      _baseControllers[stat]!.text = snap.baseText[stat]!;
      _evControllers[stat]!.text = snap.evText[stat]!;
      _ivControllers[stat]!.text = snap.ivText[stat]!;
    }
    _syncInputsToModels();
  }

  @override
  void initState() {
    super.initState();
    _catalog = PokemonCatalog.load();
    _levelController.text = _activeSnapshot.level.toString();
    //make one controller per stat
    _baseControllers = {for (final s in _stats) s: TextEditingController()};
    _evControllers = {for (final s in _stats) s: TextEditingController()};
    _ivControllers = {for (final s in _stats) s: TextEditingController()};
    _finalControllers = {for (final s in _stats) s: TextEditingController()};
  } //end of initState

  @override
  void dispose() {
    //clean up every controller
    for (final c in [
      ..._baseControllers.values,
      ..._evControllers.values,
      ..._ivControllers.values,
      ..._finalControllers.values,
      _levelController,
      _powerController,
    ]) {
      c.dispose();
    } //end of for
    super.dispose();
  } //end of dispose

  Widget _pokemonSearch() {
    return FutureBuilder<PokemonCatalog>(
      future: _catalog,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Row(
            children: [
              const Expanded(
                child: Text('Could not load the Pokémon catalog.'),
              ),
              TextButton(
                onPressed: () =>
                    setState(() => _catalog = PokemonCatalog.load()),
                child: const Text('Retry'),
              ),
            ],
          );
        }
        final catalog = snapshot.data;
        if (catalog == null) {
          return const LinearProgressIndicator(
            semanticsLabel: 'Loading Pokémon catalog',
          );
        }

        final side = _activeSnapshot;
        return Autocomplete<PokemonEntry>(
          key: ValueKey(_isAttacking),
          initialValue: TextEditingValue(text: _searchQueries[side] ?? ''),
          displayStringForOption: (entry) => entry.name,
          optionsBuilder: (value) => catalog.searchByName(value.text).take(12),
          fieldViewBuilder: (context, controller, focusNode, onSubmitted) {
            return TextField(
              controller: controller,
              focusNode: focusNode,
              onChanged: (query) => _searchQueries[side] = query,
              onSubmitted: (_) => onSubmitted(),
              decoration: _pillDecoration().copyWith(
                labelText: _isAttacking
                    ? 'Search attacking Pokémon'
                    : 'Search defending Pokémon',
                prefixIcon: const Icon(Icons.search),
              ),
            );
          },
          onSelected: (entry) {
            setState(() {
              _searchQueries[side] = entry.name;
              _type1 = entry.types.first.name;
              _type2 = entry.types.length == 2 ? entry.types[1].name : null;
              for (var i = 0; i < _stats.length; i++) {
                _baseControllers[_stats[i]]!.text = '${entry.baseStats[i]}';
              }
              _syncInputsToModels();
            });
          },
        );
      },
    );
  }

  Widget _baseStatsChart() {
    final stats = [
      for (final stat in _stats) int.tryParse(_baseControllers[stat]!.text),
    ];
    if (stats.any((stat) => stat == null)) return const SizedBox.shrink();

    return Column(
      children: [
        Row(
          children: [
            const Expanded(child: Text('Base Stats')),
            MergeSemantics(
              child: Row(
                children: [
                  const Text('Bar chart'),
                  Switch(
                    value: _showBars,
                    onChanged: (value) => setState(() => _showBars = value),
                  ),
                ],
              ),
            ),
          ],
        ),
        BaseStatChart(stats: stats.cast<int>(), showBars: _showBars),
        const SizedBox(height: 16),
      ],
    );
  }

  //pill style used by every box
  InputDecoration _pillDecoration({String? hint, Color color = _pill}) {
    return InputDecoration(
      filled: true,
      fillColor: color,
      hintText: hint,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(20),
        borderSide: BorderSide.none,
      ), //end of OutlineInputBorder
    ); //end of InputDecoration
  } //end of _pillDecoration

  //number box (EV, IV, final stat)
  Widget _numberField(
    TextEditingController controller, {
    int? maxValue,
    int minValue = 0,
    Color color = _pill,
    bool readOnly = false,
    String? label,
  }) {
    return TextField(
      controller: controller,
      readOnly: readOnly,
      textAlign: TextAlign.center,
      keyboardType: TextInputType.number,
      onChanged: readOnly ? null : (_) => setState(() => _syncInputsToModels()),
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        if (maxValue != null) _MaxValueFormatter(maxValue, min: minValue),
      ],
      //end of inputFormatters
      decoration: _pillDecoration(color: color).copyWith(labelText: label),
    ); //end of TextField
  } //end of _numberField

  //dropdown (types, natures)
  Widget _dropdown({
    required String hint,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    String? value,
    Color color = _pill,
  }) {
    return InputDecorator(
      decoration: _pillDecoration(color: color).copyWith(labelText: hint),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          isDense: true,
          value: value,
          hint: const Text('Select', style: TextStyle(fontSize: 13)),
          borderRadius: BorderRadius.circular(16),
          items: items.map((item) {
            return DropdownMenuItem<String>(value: item, child: Text(item));
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  //centered text label
  Widget _label(String text, {double size = 14}) {
    return Center(
      child: Text(
        text,
        style: TextStyle(fontSize: size, fontWeight: FontWeight.w500),
      ), //end of Text
    ); //end of Center
  } //end of _label

  //headers
  TableRow _headerRow() {
    return TableRow(
      children: [
        const SizedBox(),
        _label('Base', size: 16),
        _label('EVS', size: 16),
        _label('IVS', size: 16),
        _label('Final Stat', size: 16),
      ], //end of children
    ); //end of TableRow
  } //end of _headerRow

  //stats (1 label + the 3 input fields)
  TableRow _statRow(String stat) {
    return TableRow(
      children: [
        //stat label
        Padding(
          padding: const EdgeInsets.all(6),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: _pill,
              borderRadius: BorderRadius.circular(20),
            ), //end of BoxDecoration
            child: _label(stat, size: 16),
          ), //end of Container
        ), //end of Padding
        //base stat box
        Padding(
          padding: const EdgeInsets.all(6),
          child: _numberField(_baseControllers[stat]!, maxValue: 255),
        ), //end of Padding
        //EV box
        Padding(
          padding: const EdgeInsets.all(6),
          child: _numberField(_evControllers[stat]!, maxValue: 252),
        ), //end of Padding
        //IV box
        Padding(
          padding: const EdgeInsets.all(6),
          child: _numberField(_ivControllers[stat]!, maxValue: 31),
        ), //end of Padding
        //final stat box
        Padding(
          padding: const EdgeInsets.all(6),
          child: _numberField(_finalControllers[stat]!, readOnly: true),
        ), //end of Padding
      ], //end of children
    ); //end of TableRow
  } //end of _statRow

  //text under the nature dropdown
  String _natureEffect() {
    if (_nature == null) return '';
    final effect = _natures[_nature]!;
    if (effect.isEmpty) return 'No stat change';
    return '+${effect[0]}   -${effect[1]}';
  } //end of _natureEffect

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      //background color
      backgroundColor: _bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              //toggle button
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _pill,
                    foregroundColor: Colors.black87,
                  ), //end of styleFrom
                  onPressed: () {
                    setState(() {
                      _syncInputsToModels(); // save current side
                      _isAttacking = !_isAttacking;
                      _loadActiveSide();
                    }); //end of setState
                  }, //end of onPressed
                  child: Text(
                    _isAttacking
                        ? 'Switch to defending\npokemon stats'
                        : 'Switch to attacking\npokemon stats',
                    textAlign: TextAlign.center,
                  ), //end of Text
                ), //end of FilledButton
              ),
              //end of Align
              const SizedBox(height: 24),

              //screen title
              const Center(
                child: Text(
                  'Final Calculation Range',
                  style: TextStyle(fontSize: 26),
                ), //end of Text
              ),
              //end of Center
              const SizedBox(height: 24),

              _pokemonSearch(),
              const SizedBox(height: 12),
              _baseStatsChart(),
              _numberField(
                _levelController,
                minValue: 1,
                maxValue: 100,
                label: 'Level',
              ),
              const SizedBox(height: 16),

              //type 1/type 2 row
              Row(
                children: [
                  Expanded(
                    child: _dropdown(
                      hint: 'Type 1',
                      value: _type1,
                      items: _types,
                      onChanged: (v) {
                        setState(() {
                          _type1 = v;
                          _syncInputsToModels();
                        }); //end of setState
                      }, //end of onChanged
                    ), //end of _dropdown
                  ), //end of Expanded
                  const SizedBox(width: 16),
                  Expanded(
                    child: _dropdown(
                      hint: 'Type 2',
                      value: _type2,
                      items: _types,
                      onChanged: (v) {
                        setState(() {
                          _type2 = v;
                          _syncInputsToModels();
                        }); //end of setState
                      }, //end of onChanged
                    ), //end of _dropdown
                  ), //end of Expanded
                ], //end of children
              ),
              //end of Row
              const SizedBox(height: 16),

              //headers + the 6 stat rows

              //Nature
              Row(
                children: [
                  Expanded(
                    child: _dropdown(
                      hint: 'Weather',
                      value: weather,
                      items: _weathers,
                      onChanged: (v) {
                        setState(() {
                          weather = v;
                        }); //end of setState
                      }, //end of onChanged
                    ), //end of _dropdown
                  ), //end of Expanded
                  const SizedBox(width: 16),
                  Expanded(
                    child: _dropdown(
                      hint: 'Terrain',
                      value: terrain,
                      items: _terrains,
                      onChanged: (v) {
                        setState(() {
                          terrain = v;
                        }); //end of setState
                      }, //end of onChanged
                    ), //end of _dropdown
                  ), //end of Expanded
                ], //end of children
              ),
              //end of Row
              const SizedBox(height: 24),

              Table(
                columnWidths: const {0: FixedColumnWidth(72)},
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                children: [
                  _headerRow(),
                  for (final stat in _stats) _statRow(stat),
                ], //end of children
              ),
              //end of Table
              const SizedBox(height: 16),

              Row(
                children: [
                  //Nature
                  Expanded(
                    child: _dropdown(
                      hint: 'Nature',
                      value: _nature,
                      items: _natures.keys.toList(),
                      onChanged: (v) {
                        setState(() {
                          _nature = v;
                          _syncInputsToModels();
                        }); //end of setState
                      }, //end of onChanged
                    ), //end of _dropdown)
                  ),
                  Expanded(
                    child: _dropdown(
                      hint: 'Ability',
                      value: ability,
                      items: Abilities.values.map((a) => a.name).toList(),
                      onChanged: (v) {
                        setState(() {
                          ability = v;
                        });
                      },
                    ),
                  ), // end of expanded ability
                  Expanded(
                    child: _dropdown(
                      hint: 'Item',
                      value: item,
                      items: HeldItems.values.map((a) => a.name).toList(),
                      onChanged: (v) {
                        setState(() {
                          item = v;
                        });
                      },
                    ),
                  ),
                ], //end of children
              ),
              const SizedBox(height: 6),
              Center(child: Text(_natureEffect())), //end of Center
              //Move/type/power
              Row(
                children: [
                  Expanded(
                    child: _dropdown(
                      hint: 'Category',
                      value: _moveCategory,
                      items: _moveCategories,
                      color: _blue,
                      onChanged: (v) {
                        setState(() {
                          _moveCategory = v;
                          _syncInputsToModels();
                        });//end of setState
                      },//end of onChagned
                    ),//end of _dropdown
                  ),//end of Expanded
                  const SizedBox(width: 12),
                  Expanded(
                    child: _dropdown(
                      hint: 'Type',
                      value: _moveType,
                      items: _types,
                      color: _blue,
                      onChanged: (v) {
                        setState(() {
                          _moveType = v;
                          _syncInputsToModels();
                        }); //end of setState
                      }, //end of onChanged
                    ), //end of _dropdown
                  ), //end of Expanded
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _powerController,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() => _syncInputsToModels()),
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: _pillDecoration(hint: 'Power', color: _blue),
                    ), //end of TextField
                  ), //end of Expanded
                ], //end of children
              ),
              const SizedBox(height: 20),

              FilledButton.icon(
                onPressed: _calculateDamage,
                icon: const Icon(Icons.calculate),
                label: const Text('Calculate damage'),
                style: FilledButton.styleFrom(
                  backgroundColor: _blue,
                  foregroundColor: Colors.black87,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),

              const SizedBox(height: 16),
              _damageResult(), //end of Row
            ], //end of children
          ), //end of Column
        ), //end of SingleChildScrollView
      ), //end of SafeArea
    ); //end of Scaffold
  } //end of build

  //function for taking the input and creating attacking and defending pokemon
  // void CalculatePokemon() {}
  Widget _damageResult() {
    if (_calculationError != null) {
      return Text(
        _calculationError!,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.red),
      );
    }

    if (_damageRange == null || _percentRange == null) {
      return const SizedBox.shrink();
    }

    return Card(
      color: _pill,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text(
              'Damage range',
              style: TextStyle(fontSize: 18),
            ),
            const SizedBox(height: 8),
            Text(
              '${_damageRange![0]} - ${_damageRange![1]} damage',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${_percentRange![0].toStringAsFixed(1)}% - '
              '${_percentRange![1].toStringAsFixed(1)}% of defender HP',
              style: const TextStyle(fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  void _calculateDamage() {
    FocusManager.instance.primaryFocus?.unfocus();
    _syncInputsToModels();

    final movePower = int.tryParse(_powerController.text.trim());

    if (movePower == null ||
        movePower <= 0 ||
        _moveType == null ||
        _moveCategory == null) {
      setState(() {
        _damageRange = null;
        _percentRange = null;
        _calculationError =
        'Enter a move power and select a move type and category.';
      });
      return;
    }

    final effects = FieldEffects(
      weather: PokemonFormSnapshot.parseWeather(weather),
      terrain: PokemonFormSnapshot.parseTerrain(terrain),
    );

    final damage = Damagecalculator().calculateDamage(
      attacker,
      defender,
      usedMove,
      effects,
    );

    final defenderHp = defender.calculateFinalStats(defender.nature)[0];

    setState(() {
      _damageRange = damage;
      _percentRange = [
        damage[0] * 100 / defenderHp,
        damage[1] * 100 / defenderHp,
      ];
      _calculationError = null;
    });
  }
} //end of _CalcUIState

//stops typing a number above max (IV 31, EV 252)
class _MaxValueFormatter extends TextInputFormatter {
  final int max;

  final int min;

  _MaxValueFormatter(this.max, {this.min = 0});

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;
    final value = int.tryParse(newValue.text);
    return (value != null && value >= min && value <= max)
        ? newValue
        : oldValue;
  } //end of formatEditUpdate
} //end of _MaxValueFormatter
