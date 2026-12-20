import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matri_kavach/Helpers/Lang.dart';
import 'package:matri_kavach/Language/Presentation/Bloc/LanguageEvents.dart';
import 'package:matri_kavach/Language/Presentation/Bloc/LanguageStates.dart';

class LanguageBloc extends Bloc<LanguageEvents, LanguageStates> {
  LanguageBloc() : super(LoadedLanguageState(code: Lang.code)) {
    on<ToggleLanguageEvent>((event, emit) {
      Lang.code = Lang.code == "hi" ? "en" : "hi";
      emit(LoadedLanguageState(code: Lang.code));
    },);
  }
}