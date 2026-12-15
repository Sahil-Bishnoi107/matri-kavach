import 'package:matri_kavach/LabourRoom/Domain/CheckinExtractor.dart';

class VoiceResult{
  CheckinDraft draft;
  String transcript;
  bool confirmed;
  VoiceResult({required this.draft,required this.transcript,required this.confirmed});
}
