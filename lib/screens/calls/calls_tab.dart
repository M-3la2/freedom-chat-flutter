import 'package:material_ui/material_ui.dart';

import '../../components/ai_avatar.dart';
import '../../components/filled_outline_button.dart';
import '../../constants.dart';
import '../../models/app_state.dart';
import '../../services/firebase_chat_service.dart';
import '../../theme.dart';

class CallsTab extends StatefulWidget {
  const CallsTab({super.key});

  @override
  State<CallsTab> createState() => _CallsTabState();
}

class _CallsTabState extends State<CallsTab> {
  bool _missedOnly = false;
  late Stream<List<CloudCallRecord>> _cloudCallsStream;

  @override
  void initState() {
    super.initState();
    _cloudCallsStream = FirebaseChatService.watchCloudCalls();
  }

  void _callBack(BuildContext context, CallRecord record, {bool? video}) {
    final isVideo = video ?? record.isVideo;
    appState.addCall(
      name: record.name,
      image: record.image,
      isVideo: isVideo,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isVideo
              ? "Starting video call with ${record.name}..."
              : "Calling ${record.name}...",
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);

    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final calls = _missedOnly
            ? appState.calls.where((c) => c.isMissed).toList()
            : appState.calls;

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    kSpaceMd,
                    kSpaceMd,
                    kSpaceMd,
                    kSpaceSm + 4,
                  ),
                  child: Row(
                    children: [
                      FillOutlineButton(
                        press: () => setState(() => _missedOnly = false),
                        text: "All Calls",
                        isFilled: !_missedOnly,
                      ),
                      const SizedBox(width: kSpaceSm),
                      FillOutlineButton(
                        press: () => setState(() => _missedOnly = true),
                        text: "Missed",
                        isFilled: _missedOnly,
                      ),
                      const Spacer(),
                      if (appState.calls.isNotEmpty)
                        TextButton.icon(
                          onPressed: () {
                            appState.clearCalls();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text("Call history cleared"),
                              ),
                            );
                          },
                          icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                          label: const Text("Clear All"),
                          style: TextButton.styleFrom(
                            foregroundColor: kErrorColor,
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: StreamBuilder<List<CloudCallRecord>>(
                    stream: _cloudCallsStream,
                    builder: (context, cloudSnap) {
                      final cloudCalls = cloudSnap.data ?? const [];
                      if (calls.isEmpty && cloudCalls.isEmpty) {
                        return Center(
                          child: Text(
                            "No call history",
                            style: TextStyle(color: colors.textMuted),
                          ),
                        );
                      }
                      return ListView(
                        padding: const EdgeInsets.fromLTRB(
                          kSpaceMd,
                          kSpaceXs,
                          kSpaceMd,
                          kSpaceLg,
                        ),
                        children: [
                          if (cloudCalls.isNotEmpty) ...[
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.cloud_done_outlined,
                                    size: 16,
                                    color: colors.online,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    "Saved Cloud Calls (${cloudCalls.length})",
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ),
                            ...cloudCalls.map((c) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Material(
                                    color: colors.surface,
                                    shape: RoundedRectangleBorder(
                                      borderRadius:
                                          BorderRadius.circular(kRadiusLg),
                                      side: BorderSide(color: colors.border),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: ListTile(
                                      leading: UserAvatar(
                                        radius: 22,
                                        avatarId: c.calleeAvatar,
                                      ),
                                      title: Text(
                                        c.calleeName,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      subtitle: Text(
                                        "${c.isVideo ? 'Video' : 'Audio'} • Saved in Firestore",
                                        style: TextStyle(
                                          color: colors.textMuted,
                                          fontSize: 12.5,
                                        ),
                                      ),
                                      trailing: IconButton.filledTonal(
                                        icon: Icon(
                                          c.isVideo
                                              ? Icons.videocam_outlined
                                              : Icons.call_outlined,
                                          size: 19,
                                        ),
                                        onPressed: () {
                                          appState.addCall(
                                            name: c.calleeName,
                                            image: c.calleeAvatar,
                                            isVideo: c.isVideo,
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                )),
                            const SizedBox(height: 10),
                          ],
                          ...calls.map((record) {
                            final originalIndex =
                                appState.calls.indexOf(record);
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Material(
                                color: colors.surface,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(kRadiusLg),
                                  side: BorderSide(color: colors.border),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: kSpaceMd,
                                    vertical: 6,
                                  ),
                                  leading: UserAvatar(
                                    radius: 24,
                                    avatarId: record.image,
                                    fallbackAsset: record.image,
                                  ),
                                  title: Text(
                                    record.name,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                      color:
                                          record.isMissed ? kErrorColor : null,
                                    ),
                                  ),
                                  subtitle: Row(
                                    children: [
                                      Icon(
                                        record.isMissed
                                            ? Icons.call_missed
                                            : record.isOutgoing
                                                ? Icons.call_made
                                                : Icons.call_received,
                                        size: 16,
                                        color: record.isMissed
                                            ? kErrorColor
                                            : colors.online,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        "${record.isVideo ? 'Video' : 'Audio'} • ${record.time}",
                                        style: TextStyle(
                                          color: colors.textMuted,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton.filledTonal(
                                        icon: Icon(
                                          record.isVideo
                                              ? Icons.videocam_outlined
                                              : Icons.call_outlined,
                                          size: 19,
                                        ),
                                        tooltip: "Call back",
                                        onPressed: () =>
                                            _callBack(context, record),
                                      ),
                                      const SizedBox(width: 6),
                                      IconButton(
                                        icon: Icon(
                                          Icons.delete_outline,
                                          color: colors.textMuted,
                                          size: 20,
                                        ),
                                        tooltip: "Remove",
                                        onPressed: () {
                                          if (originalIndex != -1) {
                                            appState
                                                .removeCallAt(originalIndex);
                                          }
                                        },
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
