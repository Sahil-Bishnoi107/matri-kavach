import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:matri_kavach/Call/Presentation/Bloc/CallBloc.dart';
import 'package:matri_kavach/Call/Presentation/Bloc/CallEvents.dart';

// wraps a role's home page: while it is open this phone is that party and can ring and be rung
class CallScope extends StatefulWidget {
  final String party;
  final Widget child;
  const CallScope({super.key,required this.party,required this.child});

  @override
  State<CallScope> createState() => _CallScopeState();
}

class _CallScopeState extends State<CallScope> {
  late CallBloc callBloc;

  @override
  void initState() {
    super.initState();
    callBloc = BlocProvider.of<CallBloc>(context);
    callBloc.add(RegisterPartyEvent(party: widget.party));
  }

  @override
  void dispose() {
    callBloc.add(UnregisterPartyEvent());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
