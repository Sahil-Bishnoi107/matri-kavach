import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matri_kavach/Helpers/Fonts.dart';
import 'package:matri_kavach/Helpers/Responsive.dart';
import 'package:matri_kavach/Language/Presentation/Bloc/LanguageBloc.dart';
import 'package:matri_kavach/Language/Presentation/Bloc/LanguageEvents.dart';
import 'package:matri_kavach/Language/Presentation/Bloc/LanguageStates.dart';

// EN / हि toggle that sits at the top right of every page
class LangSwitch extends StatelessWidget {
  const LangSwitch({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LanguageBloc, LanguageStates>(
      builder: (context, state) {
        bool hi = state is LoadedLanguageState && state.code == "hi";
        return InkWell(
          onTap: () => BlocProvider.of<LanguageBloc>(context).add(ToggleLanguageEvent()),
          child: Container(
            height: 34,
            padding: const EdgeInsets.all(3),
            color: const Color(0xFFF1F2F8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _side(context, "EN", !hi),
                _side(context, "हि", hi),
              ],
            ),
          ),
        );
      },
    );
  }
}

Widget _side(BuildContext context,String text,bool active){
  return Container(
    width: 32,
    alignment: Alignment.center,
    color: active ? const Color(0xFF2E3790) : Colors.transparent,
    child: Text(text,style: TextStyle(fontFamily: Fonts.urbanist,color: active ? Colors.white : const Color(0xFF6B7080),fontWeight: FontWeight.w700,fontSize: Responsive.font(context, 12)),),
  );
}