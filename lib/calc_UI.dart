import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'Pokemon Components/Types.dart';
import 'data/pokemon_catalog.dart';
import 'widgets/base_stat_chart.dart';

class CalcUI extends StatefulWidget {
  const CalcUI({super.key});

  @override
  State<CalcUI> createState() => _CalcUIState();
} //end of CalcUI

class _CalcUIState extends State<CalcUI> {
  //colors from the mockup
  static const Color _bg = Color(0xFFFBF0BE);
  static const Color _pill = Color(0xFFCBD2DC);
  static const Color _blue = Color(0xFF8FBCF0);

  //stat labels
  static const _stats = ['HP', 'Atk', 'DEF', 'SPA', 'SDEF', 'SPD'];
  //nature options (no HP)
  final List<String> _natureStats = ['Atk', 'DEF', 'SPA', 'SDEF', 'SPD'];
  final _types = [
    for (final type in Types.values)
      if (type != Types.blank) type.name,
  ];

  //weather labels
  final List<String> _weather = ['none', 'sun', 'rain', 'sand', 'snow'];

  //terrain labels
  final List<String> _terrain = [
    'none',
    'electric',
    'grassy',
    'misty',
    'psychic',
  ];

  bool _isAttacking = true;
  bool _showBars = false;
  String? _moveType;
  late Future<PokemonCatalog> _catalog;
  final _attacker = _PokemonInputs(_stats);
  final _defender = _PokemonInputs(_stats);

  _PokemonInputs get _inputs => _isAttacking ? _attacker : _defender;

  final TextEditingController _moveController = TextEditingController();
  final TextEditingController _powerController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _catalog = PokemonCatalog.load();
  }

  @override
  void dispose() {
    _attacker.dispose();
    _defender.dispose();
    _moveController.dispose();
    _powerController.dispose();
    super.dispose();
  }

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

        final inputs = _inputs;
        return Autocomplete<PokemonEntry>(
          key: ValueKey(_isAttacking),
          initialValue: TextEditingValue(text: inputs.query),
          displayStringForOption: (entry) => entry.name,
          optionsBuilder: (value) => catalog.searchByName(value.text).take(12),
          fieldViewBuilder: (context, controller, focusNode, onSubmitted) {
            return TextField(
              controller: controller,
              focusNode: focusNode,
              onChanged: (query) => inputs.query = query,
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
              inputs.query = entry.name;
              inputs.type1 = entry.types.first.name;
              inputs.type2 = entry.types.length == 2
                  ? entry.types[1].name
                  : null;
              for (var i = 0; i < _stats.length; i++) {
                inputs.base[_stats[i]]!.text = '${entry.baseStats[i]}';
              }
            });
          },
        );
      },
    );
  }

  Widget _baseStatsChart() {
    final stats = [
      for (final stat in _stats) int.tryParse(_inputs.base[stat]!.text),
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
    Color color = _pill,
    bool readOnly = false,
    ValueChanged<String>? onChanged,
  }) {
    return TextField(
      controller: controller,
      readOnly: readOnly,
      onChanged: onChanged,
      textAlign: TextAlign.center,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        if (maxValue != null) _MaxValueFormatter(maxValue),
      ], //end of inputFormatters
      decoration: _pillDecoration(color: color),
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
          child: _numberField(
            _inputs.base[stat]!,
            maxValue: 255,
            onChanged: (_) => setState(() {}),
          ),
        ), //end of Padding
        //EV box
        Padding(
          padding: const EdgeInsets.all(6),
          child: _numberField(_inputs.ev[stat]!, maxValue: 252),
        ), //end of Padding
        //IV box
        Padding(
          padding: const EdgeInsets.all(6),
          child: _numberField(_inputs.iv[stat]!, maxValue: 31),
        ), //end of Padding
        //final stat box
        Padding(
          padding: const EdgeInsets.all(6),
          child: _numberField(_inputs.finalStats[stat]!, readOnly: true),
        ), //end of Padding
      ], //end of children
    ); //end of TableRow
  } //end of _statRow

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
                      _isAttacking = !_isAttacking;
                    }); //end of setState
                  }, //end of onPressed
                  child: Text(
                    _isAttacking
                        ? 'Switch to defending\npokemon stats'
                        : 'Switch to attacking\npokemon stats',
                    textAlign: TextAlign.center,
                  ), //end of Text
                ), //end of FilledButton
              ), //end of Align
              const SizedBox(height: 24),

              //screen title
              const Center(
                child: Text(
                  'Final Calculation Range',
                  style: TextStyle(fontSize: 26),
                ), //end of Text
              ), //end of Center
              const SizedBox(height: 24),

              _pokemonSearch(),
              const SizedBox(height: 12),
              _baseStatsChart(),

              //type 1/type 2 row
              Row(
                children: [
                  Expanded(
                    child: _dropdown(
                      hint: 'Type 1',
                      value: _inputs.type1,
                      items: _types,
                      onChanged: (v) {
                        setState(() {
                          _inputs.type1 = v;
                        }); //end of setState
                      }, //end of onChanged
                    ), //end of _dropdown
                  ), //end of Expanded
                  const SizedBox(width: 16),
                  Expanded(
                    child: _dropdown(
                      hint: 'Type 2',
                      value: _inputs.type2,
                      items: _types,
                      onChanged: (v) {
                        setState(() {
                          _inputs.type2 = v;
                        }); //end of setState
                      }, //end of onChanged
                    ), //end of _dropdown
                  ), //end of Expanded
                ], //end of children
              ), //end of Row
              const SizedBox(height: 16),

              //headers + the 6 stat rows
              Table(
                columnWidths: const {0: FixedColumnWidth(72)},
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                children: [
                  _headerRow(),
                  for (final stat in _stats) _statRow(stat),
                ], //end of children
              ), //end of Table
              const SizedBox(height: 16),

              //Nature
              Row(
                children: [
                  Expanded(
                    child: _dropdown(
                      hint: 'Nature +',
                      value: _inputs.naturePlus,
                      items: _natureStats,
                      onChanged: (v) {
                        setState(() {
                          _inputs.naturePlus = v;
                        }); //end of setState
                      }, //end of onChanged
                    ), //end of _dropdown
                  ), //end of Expanded
                  const SizedBox(width: 16),
                  Expanded(
                    child: _dropdown(
                      hint: 'Nature -',
                      value: _inputs.natureMinus,
                      items: _natureStats,
                      onChanged: (v) {
                        setState(() {
                          _inputs.natureMinus = v;
                        }); //end of setState
                      }, //end of onChanged
                    ), //end of _dropdown
                  ), //end of Expanded
                ], //end of children
              ), //end of Row
              const SizedBox(height: 24),

              //Move/type/power
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _moveController,
                      decoration: _pillDecoration(hint: 'Move', color: _blue),
                    ), //end of TextField
                  ), //end of Expanded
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
                        }); //end of setState
                      }, //end of onChanged
                    ), //end of _dropdown
                  ), //end of Expanded
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _powerController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: _pillDecoration(hint: 'Power', color: _blue),
                    ), //end of TextField
                  ), //end of Expanded
                ], //end of children
              ), //end of Row
            ], //end of children
          ), //end of Column
        ), //end of SingleChildScrollView
      ), //end of SafeArea
    ); //end of Scaffold
  } //end of build
}

class _PokemonInputs {
  _PokemonInputs(List<String> stats)
    : base = _controllers(stats),
      ev = _controllers(stats),
      iv = _controllers(stats),
      finalStats = _controllers(stats);

  final Map<String, TextEditingController> base;
  final Map<String, TextEditingController> ev;
  final Map<String, TextEditingController> iv;
  final Map<String, TextEditingController> finalStats;
  String query = '';
  String? type1;
  String? type2;
  String? naturePlus;
  String? natureMinus;

  static Map<String, TextEditingController> _controllers(List<String> stats) =>
      {for (final stat in stats) stat: TextEditingController()};

  void dispose() {
    for (final controller in [
      ...base.values,
      ...ev.values,
      ...iv.values,
      ...finalStats.values,
    ]) {
      controller.dispose();
    }
  }
}

//stops typing a number above max (IV 31, EV 252)
class _MaxValueFormatter extends TextInputFormatter {
  final int max;
  _MaxValueFormatter(this.max);

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;
    final value = int.tryParse(newValue.text);
    return (value != null && value <= max) ? newValue : oldValue;
  } //end of formatEditUpdate
} //end of _MaxValueFormatter
