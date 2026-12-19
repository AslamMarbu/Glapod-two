import 'package:flutter/material.dart';
import 'package:edmaster_kids_module/edmaster_kids_module.dart';

class LaunchEdMasterKidsButton extends StatelessWidget {
  const LaunchEdMasterKidsButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      icon: const Icon(Icons.school_rounded),
      label: const Text('Open EdMaster KIDS'),
      onPressed: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => EdMasterKidsModule(
              initialChildName: 'Little Star',
              onPointsChanged: (totalLetterPts, totalNumberPts) {
                debugPrint(
                  'EdMaster KIDS Points -> Letters: $totalLetterPts, Numbers: $totalNumberPts',
                );
              },
            ),
          ),
        );
      },
    );
  }
}
