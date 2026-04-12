import 'package:http/http.dart';
import 'package:flutter/material.dart';
import 'package:flex_color_picker/flex_color_picker.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
// import 'package:flutter_colorpicker/flutter_colorpicker.dart';

void main() {
  runApp(const MaterialApp(
    home: MyApp(),
  ));
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late Color screenPickerColor;
  late Color dialogPickerColor;
  late Color dialogSelectColor;

  void initState() {
    super.initState();
    screenPickerColor = Colors.blue;
    dialogPickerColor = Colors.red;
    dialogSelectColor = const Color(0xFFA239CA);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: screenPickerColor,
        title: const Text(
          'Color Picker',
          style: TextStyle(color: Colors.white),
        ),
        centerTitle: true,
        elevation: 1,
      ),
      body: Center(
        child: ListView(
          children: [
            ListTile(
              title: const Text('Select color below.'),
              subtitle:
                  Text('${ColorTools.materialNameAndCode(screenPickerColor)}'
                      ' aka ${ColorTools.nameThatColor(screenPickerColor)}'),
              trailing: ColorIndicator(
                width: 44,
                height: 44,
                borderRadius: 22,
                color: screenPickerColor,
              ),
            ),
            SizedBox(
              width: double.infinity,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Card(
                  elevation: 2,
                  child: ColorPicker(
                    pickersEnabled: const <ColorPickerType, bool>{
                      ColorPickerType.primary: false,
                      ColorPickerType.accent: false,
                      ColorPickerType.wheel: true,
                    },
                    color: screenPickerColor,
                    onColorChanged: (Color color) =>
                        setState(() => screenPickerColor = color),
                    width: 44,
                    height: 44,
                    borderRadius: 22,
                    heading: Text(
                      'Select Color',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    subheading: Text('Select color shade',
                        style: Theme.of(context).textTheme.titleSmall),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 55, 145, 58),
        title: const Text('About', style: TextStyle(color: Colors.white)),
      ),
    );
  }
}
