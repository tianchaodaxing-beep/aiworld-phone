# Linux 截图基线清单

上游 Flutter CI 用 Ubuntu 24.04 和 Noto Color Emoji 2.051，并固定 CJK 及图标字体。Windows 重跑只用于确认像素差异和收集清单，像素差异也可能来自一期界面变化。编包机确定后在 Linux 核验实际界面，再生成基线。[CI 字体配置](../../.github/actions/linux-goldens/action.yml)

## Windows 画的，需在 Linux 重画

以下 6 张曾在 Windows 上更新。

- `app/test/access/goldens/en_phone_mode_auto_dark.png`
- `app/test/access/goldens/en_phone_mode_auto_light.png`
- `app/test/access/goldens/phone_mode_auto_dark.png`
- `app/test/access/goldens/phone_mode_auto_light.png`
- `app/test/access/goldens/phone_mode_dark.png`
- `app/test/access/goldens/phone_mode_light.png`

### 关于页源码链接

本轮在 Windows 更新了 4 张关于页截图。以下截图已在总表登记，需在 Linux 重画并核对源码链接与原作者署名的位置。

- `app/test/settings/goldens/about_dark.png`
- `app/test/settings/goldens/about_light.png`
- `app/test/update/goldens/settings_about_update_dark.png`
- `app/test/update/goldens/settings_about_update_light.png`

## 在 Windows 上出现像素差异的用例

共 984 个已核对用例。部分用例生成多张截图。按 Flutter JSON 日志逐个核对，混有功能错误的用例保留在测试失败统计里。

| 测试文件 | 用例 | 截图基线 |
|---|---|---|
| `test/access/access_golden_test.dart` | access_pick (dark) | `goldens/access_pick_dark.png` |
| `test/access/access_golden_test.dart` | access_pick (en) | `goldens/en_access_pick_light.png` |
| `test/access/access_golden_test.dart` | access_pick (light) | `goldens/access_pick_light.png` |
| `test/access/access_golden_test.dart` | access_pick_voice_metered (light) | `goldens/access_pick_voice_metered_light.png` |
| `test/access/access_golden_test.dart` | access_summary (dark) | `goldens/access_summary_dark.png` |
| `test/access/access_golden_test.dart` | access_summary (en dark) | `goldens/en_access_summary_dark.png` |
| `test/access/access_golden_test.dart` | access_summary (en) | `goldens/en_access_summary_light.png` |
| `test/access/access_golden_test.dart` | access_summary (light) | `goldens/access_summary_light.png` |
| `test/access/access_golden_test.dart` | access_summary_finish_failed (dark) | `goldens/access_summary_finish_failed_dark.png` |
| `test/access/access_golden_test.dart` | access_summary_finish_failed (light) | `goldens/access_summary_finish_failed_light.png` |
| `test/access/access_golden_test.dart` | access_walk (dark) | `goldens/access_walk_dark.png` |
| `test/access/access_golden_test.dart` | access_walk (light) | `goldens/access_walk_light.png` |
| `test/access/access_golden_test.dart` | access_walk_restricted (dark) | `goldens/access_walk_restricted_dark.png` |
| `test/access/access_golden_test.dart` | access_walk_restricted (en) | `goldens/en_access_walk_restricted_light.png` |
| `test/access/access_golden_test.dart` | access_walk_restricted (light) | `goldens/access_walk_restricted_light.png` |
| `test/access/access_golden_test.dart` | access_walk_retry (light) | `goldens/access_walk_retry_light.png` |
| `test/access/access_golden_test.dart` | access_walk_vendor (dark) | `goldens/access_walk_vendor_dark.png` |
| `test/access/access_golden_test.dart` | access_walk_vendor (light) | `goldens/access_walk_vendor_light.png` |
| `test/access/access_golden_test.dart` | system_access (dark) | `goldens/system_access_dark.png` |
| `test/access/access_golden_test.dart` | system_access (light) | `goldens/system_access_light.png` |
| `test/access/phone_mode_golden_test.dart` | en_phone_mode_auto (dark) | `goldens/en_phone_mode_auto_dark.png` |
| `test/access/phone_mode_golden_test.dart` | en_phone_mode_auto (light) | `goldens/en_phone_mode_auto_light.png` |
| `test/access/phone_mode_golden_test.dart` | phone_mode (dark) | `goldens/phone_mode_dark.png` |
| `test/access/phone_mode_golden_test.dart` | phone_mode (light) | `goldens/phone_mode_light.png` |
| `test/access/phone_mode_golden_test.dart` | phone_mode_auto (dark) | `goldens/phone_mode_auto_dark.png` |
| `test/access/phone_mode_golden_test.dart` | phone_mode_auto (light) | `goldens/phone_mode_auto_light.png` |
| `test/account/account_golden_test.dart` | account_signed_in (dark) | `goldens/account_signed_in_dark.png` |
| `test/account/account_golden_test.dart` | account_signed_in (light) | `goldens/account_signed_in_light.png` |
| `test/account/account_golden_test.dart` | account_signed_out (dark) | `goldens/account_signed_out_dark.png` |
| `test/account/account_golden_test.dart` | account_signed_out (light) | `goldens/account_signed_out_light.png` |
| `test/account/account_golden_test.dart` | account_signing_in (dark) | `goldens/account_signing_in_dark.png` |
| `test/account/account_golden_test.dart` | account_signing_in (light) | `goldens/account_signing_in_light.png` |
| `test/account/account_golden_test.dart` | account_tile (dark) | `goldens/account_tile_dark.png` |
| `test/account/account_golden_test.dart` | account_tile (light) | `goldens/account_tile_light.png` |
| `test/account/account_golden_test.dart` | connect_choose (dark) | `goldens/connect_choose_dark.png` |
| `test/account/account_golden_test.dart` | connect_choose (light) | `goldens/connect_choose_light.png` |
| `test/account/account_golden_test.dart` | connect_failure (dark) | `goldens/connect_failure_dark.png` |
| `test/account/account_golden_test.dart` | connect_failure (light) | `goldens/connect_failure_light.png` |
| `test/account/account_golden_test.dart` | connect_returned (dark) | `goldens/connect_returned_dark.png` |
| `test/account/account_golden_test.dart` | connect_returned (light) | `goldens/connect_returned_light.png` |
| `test/account/account_golden_test.dart` | connect_starting (dark) | `goldens/connect_starting_dark.png` |
| `test/account/account_golden_test.dart` | connect_starting (light) | `goldens/connect_starting_light.png` |
| `test/account/account_golden_test.dart` | connect_waiting (dark) | `goldens/connect_waiting_dark.png` |
| `test/account/account_golden_test.dart` | connect_waiting (light) | `goldens/connect_waiting_light.png` |
| `test/agents/lineage_test.dart` | golden: child conversation (dark) | `goldens/subagent_chat_dark.png` |
| `test/agents/lineage_test.dart` | golden: child conversation (light) | `goldens/subagent_chat_light.png` |
| `test/agents/lineage_test.dart` | golden: details tab (dark) | `goldens/subagents_tab_dark.png` |
| `test/agents/lineage_test.dart` | golden: details tab (light) | `goldens/subagents_tab_light.png` |
| `test/agents/lineage_test.dart` | golden: header and sheet (dark) | `goldens/subagents_header_dark.png`, `goldens/subagents_sheet_dark.png` |
| `test/agents/lineage_test.dart` | golden: header and sheet (light) | `goldens/subagents_header_light.png`, `goldens/subagents_sheet_light.png` |
| `test/agents/team_page_test.dart` | team_members (dark) | `goldens/team_members_dark.png` |
| `test/agents/team_page_test.dart` | team_members (light) | `goldens/team_members_light.png` |
| `test/agents/team_page_test.dart` | team_messages (dark) | `goldens/team_messages_dark.png` |
| `test/agents/team_page_test.dart` | team_messages (light) | `goldens/team_messages_light.png` |
| `test/agents/team_page_test.dart` | team_off (dark) | `goldens/team_off_dark.png` |
| `test/agents/team_page_test.dart` | team_off (light) | `goldens/team_off_light.png` |
| `test/agents/team_page_test.dart` | team_tasks (dark) | `goldens/team_tasks_dark.png` |
| `test/agents/team_page_test.dart` | team_tasks (light) | `goldens/team_tasks_light.png` |
| `test/agents/thinking_translate_test.dart` | golden: offer (dark) | `goldens/thinking_offer_dark.png` |
| `test/agents/thinking_translate_test.dart` | golden: offer (light) | `goldens/thinking_offer_light.png` |
| `test/agents/thinking_translate_test.dart` | golden: translated reasoning (dark) | `goldens/thinking_translated_dark.png` |
| `test/agents/thinking_translate_test.dart` | golden: translated reasoning (light) | `goldens/thinking_translated_light.png` |
| `test/bots/bots_golden_test.dart` | bot_chat (dark) | `goldens/bot_chat_dark.png` |
| `test/bots/bots_golden_test.dart` | bot_chat (light) | `goldens/bot_chat_light.png` |
| `test/bots/bots_golden_test.dart` | bot_details (dark) | `goldens/bot_details_dark.png` |
| `test/bots/bots_golden_test.dart` | bot_details (light) | `goldens/bot_details_light.png` |
| `test/bots/bots_golden_test.dart` | bots_home (dark) | `goldens/bots_home_dark.png` |
| `test/bots/bots_golden_test.dart` | bots_home (light) | `goldens/bots_home_light.png` |
| `test/bots/bots_golden_test.dart` | bots_home_install (dark) | `goldens/bots_home_install_dark.png` |
| `test/bots/bots_golden_test.dart` | bots_home_install (light) | `goldens/bots_home_install_light.png` |
| `test/bots/bots_golden_test.dart` | new_bot (dark) | `goldens/new_bot_dark.png` |
| `test/bots/bots_golden_test.dart` | new_bot (light) | `goldens/new_bot_light.png` |
| `test/bots/bots_golden_test.dart` | new_room_sheet (dark) | `goldens/new_room_sheet_dark.png` |
| `test/bots/bots_golden_test.dart` | new_room_sheet (light) | `goldens/new_room_sheet_light.png` |
| `test/bots/bots_golden_test.dart` | room_chat_mention (dark) | `goldens/room_chat_mention_dark.png` |
| `test/bots/bots_golden_test.dart` | room_chat_mention (light) | `goldens/room_chat_mention_light.png` |
| `test/bots/bots_golden_test.dart` | room_details (dark) | `goldens/room_details_dark.png` |
| `test/bots/bots_golden_test.dart` | room_details (light) | `goldens/room_details_light.png` |
| `test/chat/activity_strip_golden_test.dart` | goldens (dark) speed levels | `goldens/activity_strip_levels_dark.png` |
| `test/chat/activity_strip_golden_test.dart` | goldens (dark) states | `goldens/activity_strip_states_dark.png` |
| `test/chat/activity_strip_golden_test.dart` | goldens (light) speed levels | `goldens/activity_strip_levels_light.png` |
| `test/chat/activity_strip_golden_test.dart` | goldens (light) states | `goldens/activity_strip_states_light.png` |
| `test/chat/artifact_golden_test.dart` | Markdown preview (dark) | `goldens/artifact_preview_dark.png` |
| `test/chat/artifact_golden_test.dart` | Markdown preview (light) | `goldens/artifact_preview_light.png` |
| `test/chat/artifact_golden_test.dart` | Office conversion wait (dark) | `goldens/artifact_office_dark.png` |
| `test/chat/artifact_golden_test.dart` | Office conversion wait (light) | `goldens/artifact_office_light.png` |
| `test/chat/artifact_golden_test.dart` | PDF preview (dark) | `goldens/artifact_pdf_dark.png` |
| `test/chat/artifact_golden_test.dart` | PDF preview (light) | `goldens/artifact_pdf_light.png` |
| `test/chat/artifact_golden_test.dart` | artifact actions sheet (dark) | `goldens/artifact_menu_dark.png` |
| `test/chat/artifact_golden_test.dart` | artifact actions sheet (light) | `goldens/artifact_menu_light.png` |
| `test/chat/artifact_golden_test.dart` | artifact cards (dark) | `goldens/artifacts_dark.png` |
| `test/chat/artifact_golden_test.dart` | artifact cards (light) | `goldens/artifacts_light.png` |
| `test/chat/artifact_golden_test.dart` | session artifacts page (dark) | `goldens/session_artifacts_dark.png` |
| `test/chat/artifact_golden_test.dart` | session artifacts page (light) | `goldens/session_artifacts_light.png` |
| `test/chat/chat_components_golden_test.dart` | chat components (dark) | `goldens/components_dark.png` |
| `test/chat/chat_components_golden_test.dart` | chat components (light) | `goldens/components_light.png` |
| `test/chat/chat_features_test.dart` | goldens (dark) conversation with change cards | `goldens/changes_dark.png` |
| `test/chat/chat_features_test.dart` | goldens (dark) diff page | `goldens/diff_page_dark.png` |
| `test/chat/chat_features_test.dart` | goldens (dark) feature sheet | `goldens/features_dark.png` |
| `test/chat/chat_features_test.dart` | goldens (dark) low balance banner | `goldens/low_balance_dark.png` |
| `test/chat/chat_features_test.dart` | goldens (dark) model sheet | `goldens/model_sheet_dark.png` |
| `test/chat/chat_features_test.dart` | goldens (dark) model sheet without a key | `goldens/model_empty_dark.png` |
| `test/chat/chat_features_test.dart` | goldens (dark) slash palette | `goldens/slash_palette_dark.png` |
| `test/chat/chat_features_test.dart` | goldens (dark) usage sheet with balance | `goldens/usage_sheet_dark.png` |
| `test/chat/chat_features_test.dart` | goldens (light) conversation with change cards | `goldens/changes_light.png` |
| `test/chat/chat_features_test.dart` | goldens (light) diff page | `goldens/diff_page_light.png` |
| `test/chat/chat_features_test.dart` | goldens (light) feature sheet | `goldens/features_light.png` |
| `test/chat/chat_features_test.dart` | goldens (light) low balance banner | `goldens/low_balance_light.png` |
| `test/chat/chat_features_test.dart` | goldens (light) model sheet | `goldens/model_sheet_light.png` |
| `test/chat/chat_features_test.dart` | goldens (light) model sheet without a key | `goldens/model_empty_light.png` |
| `test/chat/chat_features_test.dart` | goldens (light) slash palette | `goldens/slash_palette_light.png` |
| `test/chat/chat_features_test.dart` | goldens (light) usage sheet with balance | `goldens/usage_sheet_light.png` |
| `test/chat/chat_golden_test.dart` | auto-approve mode (dark) | `goldens/auto_approve_dark.png` |
| `test/chat/chat_golden_test.dart` | auto-approve mode (light) | `goldens/auto_approve_light.png` |
| `test/chat/chat_golden_test.dart` | conversation with approval (dark) | `goldens/conversation_dark.png` |
| `test/chat/chat_golden_test.dart` | conversation with approval (en) | `goldens/en_conversation_light.png` |
| `test/chat/chat_golden_test.dart` | conversation with approval (light) | `goldens/conversation_light.png` |
| `test/chat/chat_golden_test.dart` | conversation, full transcript (dark) | `goldens/conversation_full_dark.png` |
| `test/chat/chat_golden_test.dart` | conversation, full transcript (light) | `goldens/conversation_full_light.png` |
| `test/chat/chat_golden_test.dart` | empty new chat (dark) | `goldens/empty_dark.png` |
| `test/chat/chat_golden_test.dart` | empty new chat (en) | `goldens/en_empty_light.png` |
| `test/chat/chat_golden_test.dart` | empty new chat (light) | `goldens/empty_light.png` |
| `test/chat/chat_golden_test.dart` | streaming answer (dark) | `goldens/streaming_dark.png` |
| `test/chat/chat_golden_test.dart` | streaming answer (light) | `goldens/streaming_light.png` |
| `test/chat/chat_shell_test.dart` | send options sheet (dark) | `goldens/send_options_dark.png` |
| `test/chat/chat_shell_test.dart` | send options sheet (light) | `goldens/send_options_light.png` |
| `test/chat/composer_mention_picker_test.dart` | golden: chips in the draft (dark) | `goldens/composer_mention_chips_dark.png` |
| `test/chat/composer_mention_picker_test.dart` | golden: chips in the draft (light) | `goldens/composer_mention_chips_light.png` |
| `test/chat/composer_mention_picker_test.dart` | golden: picker over the chat (dark) | `goldens/composer_mention_picker_dark.png` |
| `test/chat/composer_mention_picker_test.dart` | golden: picker over the chat (light) | `goldens/composer_mention_picker_light.png` |
| `test/chat/composer_mention_test.dart` | golden: sent and sending bubbles (dark) | `goldens/composer_mention_bubble_dark.png` |
| `test/chat/composer_mention_test.dart` | golden: sent and sending bubbles (light) | `goldens/composer_mention_bubble_light.png` |
| `test/chat/composer_voice_test.dart` | golden: mic, then dictating (dark) | `goldens/composer_voice_idle_dark.png`, `goldens/composer_voice_listening_dark.png` |
| `test/chat/composer_voice_test.dart` | golden: mic, then dictating (light) | `goldens/composer_voice_idle_light.png`, `goldens/composer_voice_listening_light.png` |
| `test/chat/dock/dock_golden_test.dart` | goldens (dark) deck: todo, goal, strip folded into one row, then spread | `goldens/dock_deck_folded_dark.png`, `goldens/dock_deck_spread_dark.png` |
| `test/chat/dock/dock_golden_test.dart` | goldens (dark) goal sheet | `goldens/dock_goal_sheet_dark.png` |
| `test/chat/dock/dock_golden_test.dart` | goldens (dark) goal sheet, blocked | `goldens/dock_goal_blocked_dark.png` |
| `test/chat/dock/dock_golden_test.dart` | goldens (dark) stack, checklist open | `goldens/dock_open_dark.png` |
| `test/chat/dock/dock_golden_test.dart` | goldens (dark) stack: todo, goal, strip, composer over the chat | `goldens/dock_stack_dark.png` |
| `test/chat/dock/dock_golden_test.dart` | goldens (dark) states | `goldens/dock_states_dark.png` |
| `test/chat/dock/dock_golden_test.dart` | goldens (dark) 清除 confirmation | `goldens/dock_goal_clear_dark.png` |
| `test/chat/dock/dock_golden_test.dart` | goldens (light) deck: todo, goal, strip folded into one row, then spread | `goldens/dock_deck_folded_light.png`, `goldens/dock_deck_spread_light.png` |
| `test/chat/dock/dock_golden_test.dart` | goldens (light) goal sheet | `goldens/dock_goal_sheet_light.png` |
| `test/chat/dock/dock_golden_test.dart` | goldens (light) goal sheet, blocked | `goldens/dock_goal_blocked_light.png` |
| `test/chat/dock/dock_golden_test.dart` | goldens (light) stack, checklist open | `goldens/dock_open_light.png` |
| `test/chat/dock/dock_golden_test.dart` | goldens (light) stack: todo, goal, strip, composer over the chat | `goldens/dock_stack_light.png` |
| `test/chat/dock/dock_golden_test.dart` | goldens (light) states | `goldens/dock_states_light.png` |
| `test/chat/dock/dock_golden_test.dart` | goldens (light) 清除 confirmation | `goldens/dock_goal_clear_light.png` |
| `test/chat/dsh_ui/dsh_ui_dialect_golden_test.dart` | genui dialect (dark) | `goldens/dsh_ui_dialect_dark.png` |
| `test/chat/dsh_ui/dsh_ui_dialect_golden_test.dart` | genui dialect (light) | `goldens/dsh_ui_dialect_light.png` |
| `test/chat/dsh_ui/dsh_ui_golden_test.dart` | dsh-ui answers (dark) | `goldens/dsh_ui_answers_dark.png` |
| `test/chat/dsh_ui/dsh_ui_golden_test.dart` | dsh-ui answers (light) | `goldens/dsh_ui_answers_light.png` |
| `test/chat/dsh_ui/dsh_ui_golden_test.dart` | dsh-ui content (dark) | `goldens/dsh_ui_content_dark.png` |
| `test/chat/dsh_ui/dsh_ui_golden_test.dart` | dsh-ui content (light) | `goldens/dsh_ui_content_light.png` |
| `test/chat/dsh_ui/dsh_ui_golden_test.dart` | dsh-ui display (dark) | `goldens/dsh_ui_display_dark.png` |
| `test/chat/dsh_ui/dsh_ui_golden_test.dart` | dsh-ui display (light) | `goldens/dsh_ui_display_light.png` |
| `test/chat/dsh_ui/dsh_ui_golden_test.dart` | dsh-ui states (dark) | `goldens/dsh_ui_states_dark.png` |
| `test/chat/dsh_ui/dsh_ui_golden_test.dart` | dsh-ui states (light) | `goldens/dsh_ui_states_light.png` |
| `test/chat/empty_actions_test.dart` | goldens (dark) 360dp, large text | `goldens/empty_tiers_narrow_dark.png` |
| `test/chat/empty_actions_test.dart` | goldens (dark) connected, in a workspace | `goldens/empty_tiers_dark.png` |
| `test/chat/empty_actions_test.dart` | goldens (dark) engine unreachable | `goldens/empty_tiers_failed_dark.png` |
| `test/chat/empty_actions_test.dart` | goldens (light) 360dp, large text | `goldens/empty_tiers_narrow_light.png` |
| `test/chat/empty_actions_test.dart` | goldens (light) connected, in a workspace | `goldens/empty_tiers_light.png` |
| `test/chat/empty_actions_test.dart` | goldens (light) engine unreachable | `goldens/empty_tiers_failed_light.png` |
| `test/chat/fork_toast_test.dart` | golden: fork toast (dark) | `goldens/fork_toast_dark.png` |
| `test/chat/fork_toast_test.dart` | golden: fork toast (light) | `goldens/fork_toast_light.png` |
| `test/chat/header_schedule_golden_test.dart` | goldens (dark) one task: its sheet | `goldens/header_schedule_sheet_dark.png` |
| `test/chat/header_schedule_golden_test.dart` | goldens (dark) several tasks: the list | `goldens/header_schedule_list_dark.png` |
| `test/chat/header_schedule_golden_test.dart` | goldens (dark) the pill with its clock at 1, 1.3 and 2 | `goldens/header_schedule_bar_dark.png` |
| `test/chat/header_schedule_golden_test.dart` | goldens (light) one task: its sheet | `goldens/header_schedule_sheet_light.png` |
| `test/chat/header_schedule_golden_test.dart` | goldens (light) several tasks: the list | `goldens/header_schedule_list_light.png` |
| `test/chat/header_schedule_golden_test.dart` | goldens (light) the pill with its clock at 1, 1.3 and 2 | `goldens/header_schedule_bar_light.png` |
| `test/chat/markdown_golden_test.dart` | a reply mid-stream (dark) | `goldens/markdown_streaming_dark.png` |
| `test/chat/markdown_golden_test.dart` | a reply mid-stream (light) | `goldens/markdown_streaming_light.png` |
| `test/chat/markdown_golden_test.dart` | headings, lists, quotes and alerts (dark) | `goldens/markdown_text_dark.png` |
| `test/chat/markdown_golden_test.dart` | headings, lists, quotes and alerts (light) | `goldens/markdown_text_light.png` |
| `test/chat/markdown_golden_test.dart` | reply with maths and images (dark) | `goldens/markdown_math_dark.png` |
| `test/chat/markdown_golden_test.dart` | reply with maths and images (light) | `goldens/markdown_math_light.png` |
| `test/chat/markdown_golden_test.dart` | tables, code and the rest (dark) | `goldens/markdown_blocks_dark.png` |
| `test/chat/markdown_golden_test.dart` | tables, code and the rest (light) | `goldens/markdown_blocks_light.png` |
| `test/chat/message_flow_test.dart` | golden: a quoted question's bubble (dark) | `goldens/bubble_quote_dark.png` |
| `test/chat/message_flow_test.dart` | golden: a quoted question's bubble (light) | `goldens/bubble_quote_light.png` |
| `test/chat/message_flow_test.dart` | golden: the last reply's row (dark) | `goldens/reply_row_dark.png` |
| `test/chat/message_flow_test.dart` | golden: the last reply's row (light) | `goldens/reply_row_light.png` |
| `test/chat/message_menu_test.dart` | golden: a picture's menu (dark) | `goldens/image_menu_dark.png` |
| `test/chat/message_menu_test.dart` | golden: a picture's menu (light) | `goldens/image_menu_light.png` |
| `test/chat/message_menu_test.dart` | golden: a reply's menu (dark) | `goldens/message_menu_dark.png` |
| `test/chat/message_menu_test.dart` | golden: a reply's menu (light) | `goldens/message_menu_light.png` |
| `test/chat/model_sheet_test.dart` | goldens (dark) a model without efforts | `goldens/model_sheet_no_effort_dark.png` |
| `test/chat/model_sheet_test.dart` | goldens (dark) crowded channels | `goldens/model_sheet_crowded_dark.png` |
| `test/chat/model_sheet_test.dart` | goldens (dark) two channels, effort shown | `goldens/model_sheet_channels_dark.png` |
| `test/chat/model_sheet_test.dart` | goldens (light) a model without efforts | `goldens/model_sheet_no_effort_light.png` |
| `test/chat/model_sheet_test.dart` | goldens (light) crowded channels | `goldens/model_sheet_crowded_light.png` |
| `test/chat/model_sheet_test.dart` | goldens (light) two channels, effort shown | `goldens/model_sheet_channels_light.png` |
| `test/chat/plus_panel_test.dart` | goldens panel at 320 ×1.3 (dark) | `goldens/plus_panel_320_dark.png` |
| `test/chat/plus_panel_test.dart` | goldens panel at 320 ×1.3 (light) | `goldens/plus_panel_320_light.png` |
| `test/chat/plus_panel_test.dart` | goldens panel with 生成, 本对话 and 手机操控 (dark) | `goldens/plus_panel_dark.png` |
| `test/chat/plus_panel_test.dart` | goldens panel with 生成, 本对话 and 手机操控 (light) | `goldens/plus_panel_light.png` |
| `test/chat/plus_panel_test.dart` | goldens permission pill (dark) | `goldens/permission_pill_dark.png` |
| `test/chat/plus_panel_test.dart` | goldens permission pill (light) | `goldens/permission_pill_light.png` |
| `test/chat/plus_panel_test.dart` | goldens 本对话的权限 (dark) | `goldens/plus_panel_permission_dark.png` |
| `test/chat/plus_panel_test.dart` | goldens 本对话的权限 (light) | `goldens/plus_panel_permission_light.png` |
| `test/chat/quote_test.dart` | golden: quote chip, then with attachments (dark) | `goldens/quote_chip_dark.png`, `goldens/quote_chip_tray_dark.png` |
| `test/chat/quote_test.dart` | golden: quote chip, then with attachments (light) | `goldens/quote_chip_light.png`, `goldens/quote_chip_tray_light.png` |
| `test/chat/run_info_golden_test.dart` | goldens (dark) change page | `goldens/run_diff_dark.png` |
| `test/chat/run_info_golden_test.dart` | goldens (dark) finished turn | `goldens/run_finished_dark.png` |
| `test/chat/run_info_golden_test.dart` | goldens (dark) finished turn, process open | `goldens/run_finished_open_dark.png` |
| `test/chat/run_info_golden_test.dart` | goldens (dark) running turn | `goldens/run_running_dark.png` |
| `test/chat/run_info_golden_test.dart` | goldens (dark) step detail: a command that waited for approval | `goldens/run_step_tool_dark.png` |
| `test/chat/run_info_golden_test.dart` | goldens (dark) step detail: a model request | `goldens/run_step_model_dark.png` |
| `test/chat/run_info_golden_test.dart` | goldens (dark) trajectory sheet | `goldens/run_trajectory_dark.png` |
| `test/chat/run_info_golden_test.dart` | goldens (dark) trajectory sheet, running | `goldens/run_trajectory_live_dark.png` |
| `test/chat/run_info_golden_test.dart` | goldens (light) change page | `goldens/run_diff_light.png` |
| `test/chat/run_info_golden_test.dart` | goldens (light) finished turn | `goldens/run_finished_light.png` |
| `test/chat/run_info_golden_test.dart` | goldens (light) finished turn, process open | `goldens/run_finished_open_light.png` |
| `test/chat/run_info_golden_test.dart` | goldens (light) running turn | `goldens/run_running_light.png` |
| `test/chat/run_info_golden_test.dart` | goldens (light) step detail: a command that waited for approval | `goldens/run_step_tool_light.png` |
| `test/chat/run_info_golden_test.dart` | goldens (light) step detail: a model request | `goldens/run_step_model_light.png` |
| `test/chat/run_info_golden_test.dart` | goldens (light) trajectory sheet | `goldens/run_trajectory_light.png` |
| `test/chat/run_info_golden_test.dart` | goldens (light) trajectory sheet, running | `goldens/run_trajectory_live_light.png` |
| `test/chat/secret_mask_golden_test.dart` | masked credentials (dark) | `goldens/secret_mask_dark.png` |
| `test/chat/secret_mask_golden_test.dart` | masked credentials (light) | `goldens/secret_mask_light.png` |
| `test/chat/tool_images_test.dart` | golden en_tool_images_dark | `goldens/en_tool_images_dark.png` |
| `test/chat/tool_images_test.dart` | golden en_tool_images_light | `goldens/en_tool_images_light.png` |
| `test/chat/tool_images_test.dart` | golden tool_images_dark | `goldens/tool_images_dark.png` |
| `test/chat/tool_images_test.dart` | golden tool_images_light | `goldens/tool_images_light.png` |
| `test/common/risk_notice_test.dart` | goldens 320 wide, 2x text (light) | `goldens/risk_notice_large_text_light.png` |
| `test/common/risk_notice_test.dart` | goldens high (dark) | `goldens/risk_notice_high_dark.png` |
| `test/common/risk_notice_test.dart` | goldens high (light) | `goldens/risk_notice_high_light.png` |
| `test/common/risk_notice_test.dart` | goldens medium (dark) | `goldens/risk_notice_medium_dark.png` |
| `test/common/risk_notice_test.dart` | goldens medium (light) | `goldens/risk_notice_medium_light.png` |
| `test/common/sheet_dismissal_test.dart` | golden single affordance Brightness.dark SheetDismissal.button | `goldens/sheet_dismissal_dark_button.png` |
| `test/common/sheet_dismissal_test.dart` | golden single affordance Brightness.dark SheetDismissal.drag | `goldens/sheet_dismissal_dark_drag.png` |
| `test/common/sheet_dismissal_test.dart` | golden single affordance Brightness.light SheetDismissal.button | `goldens/sheet_dismissal_light_button.png` |
| `test/common/sheet_dismissal_test.dart` | golden single affordance Brightness.light SheetDismissal.drag | `goldens/sheet_dismissal_light_drag.png` |
| `test/community/community_page_test.dart` | group sheet golden (dark) | `goldens/community_group_dark.png` |
| `test/community/community_page_test.dart` | group sheet golden (light) | `goldens/community_group_light.png` |
| `test/community/community_page_test.dart` | hub golden (dark) | `goldens/community_dark.png` |
| `test/community/community_page_test.dart` | hub golden (light) | `goldens/community_light.png` |
| `test/cordis/cordis_page_test.dart` | goldens cordis (dark) | `goldens/cordis_dark.png` |
| `test/cordis/cordis_page_test.dart` | goldens cordis (light) | `goldens/cordis_light.png` |
| `test/cordis/cordis_page_test.dart` | goldens cordis_empty (dark) | `goldens/cordis_empty_dark.png` |
| `test/cordis/cordis_page_test.dart` | goldens cordis_empty (light) | `goldens/cordis_empty_light.png` |
| `test/cordis/cordis_page_test.dart` | goldens cordis_sheet (dark) | `goldens/cordis_sheet_dark.png` |
| `test/cordis/cordis_page_test.dart` | goldens cordis_sheet (light) | `goldens/cordis_sheet_light.png` |
| `test/diagnostics/diagnostics_export_ui_test.dart` | diagnostics_export_busy (dark) | `goldens/diagnostics_export_busy_dark.png` |
| `test/diagnostics/diagnostics_export_ui_test.dart` | diagnostics_export_busy (light) | `goldens/diagnostics_export_busy_light.png` |
| `test/diagnostics/diagnostics_export_ui_test.dart` | diagnostics_export_sheet (dark) | `goldens/diagnostics_export_sheet_dark.png` |
| `test/diagnostics/diagnostics_export_ui_test.dart` | diagnostics_export_sheet (light) | `goldens/diagnostics_export_sheet_light.png` |
| `test/drawer/drawer_golden_test.dart` | drawer_archive_undo (dark) | `goldens/drawer_archive_undo_dark.png` |
| `test/drawer/drawer_golden_test.dart` | drawer_archive_undo (light) | `goldens/drawer_archive_undo_light.png` |
| `test/drawer/drawer_golden_test.dart` | drawer_archive_undo_bulk (dark) | `goldens/drawer_archive_undo_bulk_dark.png` |
| `test/drawer/drawer_golden_test.dart` | drawer_archive_undo_bulk (light) | `goldens/drawer_archive_undo_bulk_light.png` |
| `test/drawer/drawer_golden_test.dart` | drawer_g9_empty (dark) | `goldens/drawer_g9_empty_dark.png` |
| `test/drawer/drawer_golden_test.dart` | drawer_g9_empty (light) | `goldens/drawer_g9_empty_light.png` |
| `test/drawer/drawer_golden_test.dart` | drawer_g9_filter (dark) | `goldens/drawer_g9_filter_dark.png` |
| `test/drawer/drawer_golden_test.dart` | drawer_g9_filter (light) | `goldens/drawer_g9_filter_light.png` |
| `test/drawer/drawer_golden_test.dart` | drawer_g9_folder_editor (dark) | `goldens/drawer_g9_folder_editor_dark.png` |
| `test/drawer/drawer_golden_test.dart` | drawer_g9_folder_editor (light) | `goldens/drawer_g9_folder_editor_light.png` |
| `test/drawer/drawer_golden_test.dart` | drawer_g9_folders (dark) | `goldens/drawer_g9_folders_dark.png` |
| `test/drawer/drawer_golden_test.dart` | drawer_g9_folders (en) | `goldens/en_drawer_g9_folders_light.png` |
| `test/drawer/drawer_golden_test.dart` | drawer_g9_folders (light) | `goldens/drawer_g9_folders_light.png` |
| `test/drawer/drawer_golden_test.dart` | drawer_g9_select (dark) | `goldens/drawer_g9_select_dark.png` |
| `test/drawer/drawer_golden_test.dart` | drawer_g9_select (light) | `goldens/drawer_g9_select_light.png` |
| `test/engine_settings/engine_settings_golden_test.dart` | agent_loop_locked (dark) | `goldens/agent_loop_locked_dark.png` |
| `test/engine_settings/engine_settings_golden_test.dart` | agent_loop_locked (light) | `goldens/agent_loop_locked_light.png` |
| `test/engine_settings/engine_settings_golden_test.dart` | engine_settings_hub (dark) | `goldens/engine_settings_hub_dark.png` |
| `test/engine_settings/engine_settings_golden_test.dart` | engine_settings_hub (light) | `goldens/engine_settings_hub_light.png` |
| `test/engine_settings/engine_settings_golden_test.dart` | general_settings (dark) | `goldens/general_settings_dark.png` |
| `test/engine_settings/engine_settings_golden_test.dart` | general_settings (light) | `goldens/general_settings_light.png` |
| `test/engine_settings/engine_settings_golden_test.dart` | number_sheet (dark) | `goldens/number_sheet_dark.png` |
| `test/engine_settings/engine_settings_golden_test.dart` | number_sheet (light) | `goldens/number_sheet_light.png` |
| `test/engine_settings/engine_settings_golden_test.dart` | plugin_inventory (dark) | `goldens/plugin_inventory_dark.png` |
| `test/engine_settings/engine_settings_golden_test.dart` | plugin_inventory (light) | `goldens/plugin_inventory_light.png` |
| `test/engine_settings/engine_settings_golden_test.dart` | plugin_inventory_sheet (dark) | `goldens/plugin_inventory_sheet_dark.png` |
| `test/engine_settings/engine_settings_golden_test.dart` | plugin_inventory_sheet (light) | `goldens/plugin_inventory_sheet_light.png` |
| `test/engine_settings/engine_settings_golden_test.dart` | plugin_settings_generated (dark) | `goldens/plugin_settings_generated_dark.png` |
| `test/engine_settings/engine_settings_golden_test.dart` | plugin_settings_generated (light) | `goldens/plugin_settings_generated_light.png` |
| `test/engine_settings/engine_settings_golden_test.dart` | shell_settings (dark) | `goldens/shell_settings_dark.png` |
| `test/engine_settings/engine_settings_golden_test.dart` | shell_settings (light) | `goldens/shell_settings_light.png` |
| `test/engine_settings/engine_settings_golden_test.dart` | subagent_settings (dark) | `goldens/subagent_settings_dark.png` |
| `test/engine_settings/engine_settings_golden_test.dart` | subagent_settings (light) | `goldens/subagent_settings_light.png` |
| `test/engine_settings/engine_settings_golden_test.dart` | web_search_settings (dark) | `goldens/web_search_settings_dark.png` |
| `test/engine_settings/engine_settings_golden_test.dart` | web_search_settings (light) | `goldens/web_search_settings_light.png` |
| `test/features/features_pages_test.dart` | goldens (dark) agent presets | `goldens/agent_presets_dark.png` |
| `test/features/features_pages_test.dart` | goldens (dark) all features | `goldens/all_features_dark.png` |
| `test/features/features_pages_test.dart` | goldens (dark) jobs | `goldens/jobs_dark.png` |
| `test/features/features_pages_test.dart` | goldens (dark) permission | `goldens/permission_dark.png` |
| `test/features/features_pages_test.dart` | goldens (dark) schedule detail | `goldens/schedule_detail_dark.png` |
| `test/features/features_pages_test.dart` | goldens (dark) schedules | `goldens/schedules_dark.png` |
| `test/features/features_pages_test.dart` | goldens (dark) skills | `goldens/skills_dark.png` |
| `test/features/features_pages_test.dart` | goldens (light) agent presets | `goldens/agent_presets_light.png` |
| `test/features/features_pages_test.dart` | goldens (light) all features | `goldens/all_features_light.png` |
| `test/features/features_pages_test.dart` | goldens (light) jobs | `goldens/jobs_light.png` |
| `test/features/features_pages_test.dart` | goldens (light) permission | `goldens/permission_light.png` |
| `test/features/features_pages_test.dart` | goldens (light) schedule detail | `goldens/schedule_detail_light.png` |
| `test/features/features_pages_test.dart` | goldens (light) schedules | `goldens/schedules_light.png` |
| `test/features/features_pages_test.dart` | goldens (light) skills | `goldens/skills_light.png` |
| `test/features/preset_editor_test.dart` | goldens (dark) custom preset sheet | `goldens/preset_sheet_custom_dark.png` |
| `test/features/preset_editor_test.dart` | goldens (dark) new preset | `goldens/preset_editor_new_dark.png` |
| `test/features/preset_editor_test.dart` | goldens (dark) tool switches | `goldens/preset_editor_tools_dark.png` |
| `test/features/preset_editor_test.dart` | goldens (light) custom preset sheet | `goldens/preset_sheet_custom_light.png` |
| `test/features/preset_editor_test.dart` | goldens (light) new preset | `goldens/preset_editor_new_light.png` |
| `test/features/preset_editor_test.dart` | goldens (light) tool switches | `goldens/preset_editor_tools_light.png` |
| `test/features/schedule_editor_test.dart` | goldens (dark) edit, weekly in another zone | `goldens/schedule_editor_edit_dark.png` |
| `test/features/schedule_editor_test.dart` | goldens (dark) new task | `goldens/schedule_editor_new_dark.png` |
| `test/features/schedule_editor_test.dart` | goldens (dark) time-zone sheet | `goldens/schedule_zone_sheet_dark.png` |
| `test/features/schedule_editor_test.dart` | goldens (light) edit, weekly in another zone | `goldens/schedule_editor_edit_light.png` |
| `test/features/schedule_editor_test.dart` | goldens (light) new task | `goldens/schedule_editor_new_light.png` |
| `test/features/schedule_editor_test.dart` | goldens (light) time-zone sheet | `goldens/schedule_zone_sheet_light.png` |
| `test/features/session_export_test.dart` | golden (dark) | `goldens/session_export_dark.png` |
| `test/features/session_export_test.dart` | golden (light) | `goldens/session_export_light.png` |
| `test/features/skill_use_test.dart` | golden: skill sheet (dark) | `goldens/skill_sheet_dark.png` |
| `test/features/skill_use_test.dart` | golden: skill sheet (light) | `goldens/skill_sheet_light.png` |
| `test/files/files_golden_test.dart` | Markdown with front matter (dark) | `goldens/preview_markdown_dark.png` |
| `test/files/files_golden_test.dart` | Markdown with front matter (light) | `goldens/preview_markdown_light.png` |
| `test/files/files_golden_test.dart` | files page (dark) | `goldens/files_page_dark.png` |
| `test/files/files_golden_test.dart` | files page (light) | `goldens/files_page_light.png` |
| `test/files/files_golden_test.dart` | files page in a folder (dark) | `goldens/files_folder_dark.png` |
| `test/files/files_golden_test.dart` | files page in a folder (light) | `goldens/files_folder_light.png` |
| `test/files/files_golden_test.dart` | files search (dark) | `goldens/files_search_dark.png` |
| `test/files/files_golden_test.dart` | files search (light) | `goldens/files_search_light.png` |
| `test/files/files_golden_test.dart` | large file (dark) | `goldens/preview_large_dark.png` |
| `test/files/files_golden_test.dart` | large file (light) | `goldens/preview_large_light.png` |
| `test/files/files_golden_test.dart` | table preview (dark) | `goldens/preview_table_dark.png` |
| `test/files/files_golden_test.dart` | table preview (light) | `goldens/preview_table_light.png` |
| `test/files/files_golden_test.dart` | unsupported file (dark) | `goldens/preview_unsupported_dark.png` |
| `test/files/files_golden_test.dart` | unsupported file (light) | `goldens/preview_unsupported_light.png` |
| `test/forum/forum_golden_test.dart` | forum_account (dark) | `goldens/forum_account_dark.png` |
| `test/forum/forum_golden_test.dart` | forum_account (light) | `goldens/forum_account_light.png` |
| `test/forum/forum_golden_test.dart` | forum_composer (dark) | `goldens/forum_composer_dark.png` |
| `test/forum/forum_golden_test.dart` | forum_composer (light) | `goldens/forum_composer_light.png` |
| `test/forum/forum_golden_test.dart` | forum_home (dark) | `goldens/forum_home_dark.png` |
| `test/forum/forum_golden_test.dart` | forum_home (light) | `goldens/forum_home_light.png` |
| `test/forum/forum_golden_test.dart` | forum_home_signed_out (dark) | `goldens/forum_home_signed_out_dark.png` |
| `test/forum/forum_golden_test.dart` | forum_home_signed_out (light) | `goldens/forum_home_signed_out_light.png` |
| `test/forum/forum_golden_test.dart` | forum_notifications (dark) | `goldens/forum_notifications_dark.png` |
| `test/forum/forum_golden_test.dart` | forum_notifications (light) | `goldens/forum_notifications_light.png` |
| `test/forum/forum_golden_test.dart` | forum_sign_in (dark) | `goldens/forum_sign_in_dark.png` |
| `test/forum/forum_golden_test.dart` | forum_sign_in (light) | `goldens/forum_sign_in_light.png` |
| `test/forum/forum_golden_test.dart` | forum_topic (dark) | `goldens/forum_topic_dark.png` |
| `test/forum/forum_golden_test.dart` | forum_topic (light) | `goldens/forum_topic_light.png` |
| `test/icons/app_icons_test.dart` | glyph sheet (dark) | `goldens/glyph_sheet_dark.png` |
| `test/icons/app_icons_test.dart` | glyph sheet (light) | `goldens/glyph_sheet_light.png` |
| `test/integration/wiring_test.dart` | goldens all features, every group (dark) | `goldens/all_features_full_dark.png` |
| `test/integration/wiring_test.dart` | goldens all features, every group (light) | `goldens/all_features_full_light.png` |
| `test/integration/wiring_test.dart` | goldens drawer_ds_bot (dark) | `goldens/drawer_ds_bot_dark.png` |
| `test/integration/wiring_test.dart` | goldens drawer_ds_bot (light) | `goldens/drawer_ds_bot_light.png` |
| `test/integration/wiring_test.dart` | goldens lapsed sign-in row (dark) | `goldens/notice_lapsed_dark.png` |
| `test/integration/wiring_test.dart` | goldens lapsed sign-in row (light) | `goldens/notice_lapsed_light.png` |
| `test/integration/wiring_test.dart` | goldens new chat in a workspace (dark) | `goldens/chat_empty_workspace_dark.png` |
| `test/integration/wiring_test.dart` | goldens new chat in a workspace (light) | `goldens/chat_empty_workspace_light.png` |
| `test/integration/wiring_test.dart` | goldens one-shot child, read-only (dark) | `goldens/chat_read_only_dark.png` |
| `test/integration/wiring_test.dart` | goldens one-shot child, read-only (light) | `goldens/chat_read_only_light.png` |
| `test/landscape/landscape_golden_test.dart` | phone_chat (dark) | `goldens/phone_chat_dark.png` |
| `test/landscape/landscape_golden_test.dart` | phone_chat (light) | `goldens/phone_chat_light.png` |
| `test/landscape/landscape_golden_test.dart` | phone_chat_keyboard (light) | `goldens/phone_chat_keyboard_light.png` |
| `test/landscape/landscape_golden_test.dart` | phone_chat_keyboard_draft (dark) | `goldens/phone_chat_keyboard_draft_dark.png` |
| `test/landscape/landscape_golden_test.dart` | phone_chat_keyboard_draft (light) | `goldens/phone_chat_keyboard_draft_light.png` |
| `test/landscape/landscape_golden_test.dart` | phone_detail_page (light) | `goldens/phone_detail_page_light.png` |
| `test/landscape/landscape_golden_test.dart` | phone_drawer (light) | `goldens/phone_drawer_light.png` |
| `test/landscape/landscape_golden_test.dart` | phone_settings (dark) | `goldens/phone_settings_dark.png` |
| `test/landscape/landscape_golden_test.dart` | phone_settings (light) | `goldens/phone_settings_light.png` |
| `test/landscape/landscape_golden_test.dart` | phone_share_image (light) | `goldens/phone_share_image_light.png` |
| `test/landscape/landscape_golden_test.dart` | phone_share_panel (light) | `goldens/phone_share_panel_light.png` |
| `test/landscape/landscape_golden_test.dart` | w1280_search (light) | `goldens/w1280_search_light.png` |
| `test/landscape/landscape_golden_test.dart` | w1280_terminal (light) | `goldens/w1280_terminal_light.png` |
| `test/landscape/landscape_golden_test.dart` | w600_chat (light) | `goldens/w600_chat_light.png` |
| `test/landscape/landscape_golden_test.dart` | w840_chat (dark) | `goldens/w840_chat_dark.png` |
| `test/landscape/landscape_golden_test.dart` | w840_chat (light) | `goldens/w840_chat_light.png` |
| `test/launch/launch_golden_test.dart` | at rest (dark) | `goldens/launch_rest_dark.png` |
| `test/launch/launch_golden_test.dart` | at rest (light) | `goldens/launch_rest_light.png` |
| `test/launch/launch_golden_test.dart` | hand-over frame (dark) | `goldens/launch_handover_dark.png` |
| `test/launch/launch_golden_test.dart` | hand-over frame (light) | `goldens/launch_handover_light.png` |
| `test/launch/launch_golden_test.dart` | light across the icon (dark) | `goldens/launch_sweep_dark.png` |
| `test/launch/launch_golden_test.dart` | light across the icon (light) | `goldens/launch_sweep_light.png` |
| `test/launch/launch_icon_test.dart` | golden: frost at the hand-over (13+, its own splash theme) | `goldens/launch_icon_frost_handover.png` |
| `test/launch/launch_icon_test.dart` | golden: ink at the hand-over (13+, its own splash theme) | `goldens/launch_icon_ink_handover.png` |
| `test/launch/launch_icon_test.dart` | golden: mist at the hand-over (13+, its own splash theme) | `goldens/launch_icon_mist_handover.png` |
| `test/launch/launch_icon_test.dart` | golden: night at the hand-over (13+, its own splash theme) | `goldens/launch_icon_night_handover.png` |
| `test/launch/launch_icon_test.dart` | golden: night, no system icon, coming in (dark) | `goldens/launch_noicon_in_dark.png` |
| `test/launch/launch_icon_test.dart` | golden: night, no system icon, coming in (light) | `goldens/launch_noicon_in_light.png` |
| `test/media/generate_mode_test.dart` | goldens 320dp at 1.3×: capsule and sheet (dark) | `goldens/generate_320_capsule_dark.png`, `goldens/generate_320_sheet_dark.png` |
| `test/media/generate_mode_test.dart` | goldens 320dp at 1.3×: capsule and sheet (light) | `goldens/generate_320_capsule_light.png`, `goldens/generate_320_sheet_light.png` |
| `test/media/generate_mode_test.dart` | goldens capsule beside the permission ⚠ (dark) | `goldens/generate_capsule_dark.png` |
| `test/media/generate_mode_test.dart` | goldens capsule beside the permission ⚠ (light) | `goldens/generate_capsule_light.png` |
| `test/media/generate_mode_test.dart` | goldens generation mode unavailable (dark) | `goldens/generate_unavailable_dark.png` |
| `test/media/generate_mode_test.dart` | goldens generation mode unavailable (light) | `goldens/generate_unavailable_light.png` |
| `test/media/generate_mode_test.dart` | goldens parameter sheet, image (dark) | `goldens/generate_sheet_image_dark.png` |
| `test/media/generate_mode_test.dart` | goldens parameter sheet, image (light) | `goldens/generate_sheet_image_light.png` |
| `test/media/generate_mode_test.dart` | goldens parameter sheet, video (dark) | `goldens/generate_sheet_video_dark.png` |
| `test/media/generate_mode_test.dart` | goldens parameter sheet, video (light) | `goldens/generate_sheet_video_light.png` |
| `test/media/media_golden_test.dart` | 320dp at 1.3× (dark) | `goldens/media_cards_320_dark.png` |
| `test/media/media_golden_test.dart` | 320dp at 1.3× (light) | `goldens/media_cards_320_light.png` |
| `test/media/media_golden_test.dart` | a generation request in the chat (dark) | `goldens/media_chat_dark.png` |
| `test/media/media_golden_test.dart` | a generation request in the chat (light) | `goldens/media_chat_light.png` |
| `test/media/media_golden_test.dart` | portrait batches n = 1–4 (dark) | `goldens/media_cards_portrait_dark.png` |
| `test/media/media_golden_test.dart` | portrait batches n = 1–4 (light) | `goldens/media_cards_portrait_light.png` |
| `test/media/media_golden_test.dart` | running, refused, unauthorized, three of four (dark) | `goldens/media_states_dark.png` |
| `test/media/media_golden_test.dart` | running, refused, unauthorized, three of four (light) | `goldens/media_states_light.png` |
| `test/media/media_golden_test.dart` | viewer (dark) | `goldens/media_viewer_dark.png` |
| `test/media/media_golden_test.dart` | viewer (light) | `goldens/media_viewer_light.png` |
| `test/media/media_golden_test.dart` | wide batches n = 1–4, a video and a gone file (dark) | `goldens/media_cards_wide_dark.png` |
| `test/media/media_golden_test.dart` | wide batches n = 1–4, a video and a gone file (light) | `goldens/media_cards_wide_light.png` |
| `test/notify/background_net_test.dart` | golden blocked (dark) | `goldens/background_net_blocked_dark.png` |
| `test/notify/background_net_test.dart` | golden blocked (light) | `goldens/background_net_blocked_light.png` |
| `test/notify/background_net_test.dart` | golden intro (dark) | `goldens/background_net_intro_dark.png` |
| `test/notify/background_net_test.dart` | golden intro (light) | `goldens/background_net_intro_light.png` |
| `test/notify/notify_golden_test.dart` | notify_banner_over_page (dark) | `goldens/notify_banner_over_page_dark.png` |
| `test/notify/notify_golden_test.dart` | notify_banner_over_page (light) | `goldens/notify_banner_over_page_light.png` |
| `test/notify/notify_golden_test.dart` | notify_banners (dark) | `goldens/notify_banners_dark.png` |
| `test/notify/notify_golden_test.dart` | notify_banners (light) | `goldens/notify_banners_light.png` |
| `test/notify/notify_golden_test.dart` | notify_settings (dark) | `goldens/notify_settings_dark.png` |
| `test/notify/notify_golden_test.dart` | notify_settings (light) | `goldens/notify_settings_light.png` |
| `test/notify/notify_golden_test.dart` | notify_settings_blocked (dark) | `goldens/notify_settings_blocked_dark.png` |
| `test/notify/notify_golden_test.dart` | notify_settings_blocked (light) | `goldens/notify_settings_blocked_light.png` |
| `test/notify/notify_golden_test.dart` | notify_settings_off (dark) | `goldens/notify_settings_off_dark.png` |
| `test/notify/notify_golden_test.dart` | notify_settings_off (light) | `goldens/notify_settings_off_light.png` |
| `test/notify/notify_golden_test.dart` | notify_tile (dark) | `goldens/notify_tile_dark.png` |
| `test/notify/notify_golden_test.dart` | notify_tile (light) | `goldens/notify_tile_light.png` |
| `test/onboarding/local_chat_golden_test.dart` | no runtime on this phone (dark) | `goldens/chat_missing_dark.png` |
| `test/onboarding/local_chat_golden_test.dart` | no runtime on this phone (en) | `goldens/en_chat_missing_light.png` |
| `test/onboarding/local_chat_golden_test.dart` | no runtime on this phone (light) | `goldens/chat_missing_light.png` |
| `test/onboarding/local_chat_golden_test.dart` | stopped, auto start off (light) | `goldens/chat_stopped_light.png` |
| `test/onboarding/local_optional_golden_test.dart` | drawer_missing (dark) | `goldens/drawer_missing_dark.png` |
| `test/onboarding/local_optional_golden_test.dart` | drawer_missing (light) | `goldens/drawer_missing_light.png` |
| `test/onboarding/local_optional_golden_test.dart` | engine_missing (dark) | `goldens/engine_missing_dark.png` |
| `test/onboarding/local_optional_golden_test.dart` | engine_missing (en) | `goldens/en_engine_missing_light.png` |
| `test/onboarding/local_optional_golden_test.dart` | engine_missing (light) | `goldens/engine_missing_light.png` |
| `test/onboarding/local_optional_golden_test.dart` | host_sheet_missing (dark) | `goldens/host_sheet_missing_dark.png` |
| `test/onboarding/local_optional_golden_test.dart` | host_sheet_missing (en) | `goldens/en_host_sheet_missing_light.png` |
| `test/onboarding/local_optional_golden_test.dart` | host_sheet_missing (light) | `goldens/host_sheet_missing_light.png` |
| `test/onboarding/local_optional_golden_test.dart` | install_confirm (dark) | `goldens/install_confirm_dark.png` |
| `test/onboarding/local_optional_golden_test.dart` | install_confirm (en) | `goldens/en_install_confirm_light.png` |
| `test/onboarding/local_optional_golden_test.dart` | install_confirm (light) | `goldens/install_confirm_light.png` |
| `test/onboarding/local_optional_golden_test.dart` | runtime_choice (dark) | `goldens/runtime_choice_dark.png` |
| `test/onboarding/local_optional_golden_test.dart` | runtime_choice (en) | `goldens/en_runtime_choice_light.png` |
| `test/onboarding/local_optional_golden_test.dart` | runtime_choice (light) | `goldens/runtime_choice_light.png` |
| `test/onboarding/local_optional_golden_test.dart` | runtime_choice_full (light) | `goldens/runtime_choice_full_light.png` |
| `test/onboarding/local_optional_golden_test.dart` | runtime_choice_small (light) | `goldens/runtime_choice_small_light.png` |
| `test/onboarding/local_optional_golden_test.dart` | setup_failed_remote (light) | `goldens/setup_failed_remote_light.png` |
| `test/onboarding/parallel_setup_golden_test.dart` | setup_appearance (dark) | `goldens/setup_appearance_dark.png` |
| `test/onboarding/parallel_setup_golden_test.dart` | setup_appearance (en) | `goldens/en_setup_appearance_light.png` |
| `test/onboarding/parallel_setup_golden_test.dart` | setup_appearance (light) | `goldens/setup_appearance_light.png` |
| `test/onboarding/parallel_setup_golden_test.dart` | setup_appearance_low_end (light) | `goldens/setup_appearance_low_end_light.png` |
| `test/onboarding/parallel_setup_golden_test.dart` | setup_await_sign_in (dark) | `goldens/setup_await_sign_in_dark.png` |
| `test/onboarding/parallel_setup_golden_test.dart` | setup_await_sign_in (light) | `goldens/setup_await_sign_in_light.png` |
| `test/onboarding/parallel_setup_golden_test.dart` | setup_capsule_failed (light) | `goldens/setup_capsule_failed_light.png` |
| `test/onboarding/parallel_setup_golden_test.dart` | setup_connect (dark) | `goldens/setup_connect_dark.png` |
| `test/onboarding/parallel_setup_golden_test.dart` | setup_connect (light) | `goldens/setup_connect_light.png` |
| `test/onboarding/parallel_setup_golden_test.dart` | setup_status_sheet (dark) | `goldens/setup_status_sheet_dark.png` |
| `test/onboarding/parallel_setup_golden_test.dart` | setup_status_sheet (light) | `goldens/setup_status_sheet_light.png` |
| `test/onboarding/parallel_setup_golden_test.dart` | setup_status_sheet_failed (dark) | `goldens/setup_status_sheet_failed_dark.png` |
| `test/onboarding/parallel_setup_golden_test.dart` | setup_status_sheet_failed (en) | `goldens/en_setup_status_sheet_failed_light.png` |
| `test/onboarding/parallel_setup_golden_test.dart` | setup_status_sheet_failed (light) | `goldens/setup_status_sheet_failed_light.png` |
| `test/onboarding/parallel_setup_golden_test.dart` | setup_waiting (dark) | `goldens/setup_waiting_dark.png` |
| `test/onboarding/parallel_setup_golden_test.dart` | setup_waiting (light) | `goldens/setup_waiting_light.png` |
| `test/performance/performance_golden_test.dart` | performance dark en | `goldens/performance_dark_en.png` |
| `test/performance/performance_golden_test.dart` | performance dark zh | `goldens/performance_dark_zh.png` |
| `test/performance/performance_golden_test.dart` | performance light en | `goldens/performance_light_en.png` |
| `test/performance/performance_golden_test.dart` | performance light zh | `goldens/performance_light_zh.png` |
| `test/pets/overlay/overlay_settings_tile_test.dart` | golden: on, 有事时显示, snoozed (dark) | `goldens/overlay_settings_dark.png` |
| `test/pets/overlay/overlay_settings_tile_test.dart` | golden: on, 有事时显示, snoozed (light) | `goldens/overlay_settings_light.png` |
| `test/pets/pet_golden_test.dart` | a bubble for another conversation, dark | `goldens/pet_bubble_dark.png` |
| `test/pets/pet_golden_test.dart` | a bubble for another conversation, light | `goldens/pet_bubble_light.png` |
| `test/pets/pet_golden_test.dart` | deepy held up high, the lifted pose whole, dark | `goldens/pet_held_deepy_dark.png` |
| `test/pets/pet_golden_test.dart` | deepy held up high, the lifted pose whole, light | `goldens/pet_held_deepy_light.png` |
| `test/pets/pet_golden_test.dart` | deepy on the composer, large, dark | `goldens/pet_composer_deepy_large_dark.png` |
| `test/pets/pet_golden_test.dart` | deepy on the composer, large, light | `goldens/pet_composer_deepy_large_light.png` |
| `test/pets/pet_golden_test.dart` | deepy on the composer, medium, dark | `goldens/pet_composer_deepy_medium_dark.png` |
| `test/pets/pet_golden_test.dart` | deepy on the composer, medium, light | `goldens/pet_composer_deepy_medium_light.png` |
| `test/pets/pet_golden_test.dart` | deepy on the composer, small, dark | `goldens/pet_composer_deepy_small_dark.png` |
| `test/pets/pet_golden_test.dart` | deepy on the composer, small, light | `goldens/pet_composer_deepy_small_light.png` |
| `test/pets/pet_golden_test.dart` | girl held up high, the lifted pose whole, dark | `goldens/pet_held_girl_dark.png` |
| `test/pets/pet_golden_test.dart` | girl held up high, the lifted pose whole, light | `goldens/pet_held_girl_light.png` |
| `test/pets/pet_golden_test.dart` | girl on the composer, large, dark | `goldens/pet_composer_girl_large_dark.png` |
| `test/pets/pet_golden_test.dart` | girl on the composer, large, light | `goldens/pet_composer_girl_large_light.png` |
| `test/pets/pet_golden_test.dart` | girl on the composer, medium, dark | `goldens/pet_composer_girl_medium_dark.png` |
| `test/pets/pet_golden_test.dart` | girl on the composer, medium, light | `goldens/pet_composer_girl_medium_light.png` |
| `test/pets/pet_golden_test.dart` | girl on the composer, small, dark | `goldens/pet_composer_girl_small_dark.png` |
| `test/pets/pet_golden_test.dart` | girl on the composer, small, light | `goldens/pet_composer_girl_small_light.png` |
| `test/pets/pet_golden_test.dart` | on the run strip, the whale tail aside, dark | `goldens/pet_strip_dark.png` |
| `test/pets/pet_golden_test.dart` | on the run strip, the whale tail aside, light | `goldens/pet_strip_light.png` |
| `test/pets/pet_parts_test.dart` | 宠物设置 golden (dark) | `goldens/pet_settings_dark.png` |
| `test/pets/pet_parts_test.dart` | 宠物设置 golden (en) | `goldens/en_pet_settings_light.png` |
| `test/pets/pet_parts_test.dart` | 宠物设置 golden (light) | `goldens/pet_settings_light.png` |
| `test/phone/dnd_mode_golden_test.dart` | a11y_restore_offer_root_dark | `goldens/a11y_restore_offer_root_dark.png` |
| `test/phone/dnd_mode_golden_test.dart` | a11y_restore_offer_root_light | `goldens/a11y_restore_offer_root_light.png` |
| `test/phone/dnd_mode_golden_test.dart` | a11y_restore_root_320_dark | `goldens/a11y_restore_root_320_dark.png` |
| `test/phone/dnd_mode_golden_test.dart` | a11y_restore_root_320_light | `goldens/a11y_restore_root_320_light.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_adb_pairing_320_dark | `goldens/dnd_adb_pairing_320_dark.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_adb_pairing_320_light | `goldens/dnd_adb_pairing_320_light.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_adb_pairing_dark | `goldens/dnd_adb_pairing_dark.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_adb_pairing_light | `goldens/dnd_adb_pairing_light.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_first_visit_320_dark | `goldens/dnd_first_visit_320_dark.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_first_visit_320_light | `goldens/dnd_first_visit_320_light.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_first_visit_dark | `goldens/dnd_first_visit_dark.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_first_visit_light | `goldens/dnd_first_visit_light.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_keep_adb_waiting_320_dark | `goldens/dnd_keep_adb_waiting_320_dark.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_keep_adb_waiting_320_light | `goldens/dnd_keep_adb_waiting_320_light.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_keep_root_320_dark | `goldens/dnd_keep_root_320_dark.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_keep_root_320_light | `goldens/dnd_keep_root_320_light.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_keep_root_dark | `goldens/dnd_keep_root_dark.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_keep_root_light | `goldens/dnd_keep_root_light.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_keep_sui_failed_320_dark | `goldens/dnd_keep_sui_failed_320_dark.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_keep_sui_failed_320_light | `goldens/dnd_keep_sui_failed_320_light.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_legacy_dark | `goldens/dnd_legacy_dark.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_legacy_light | `goldens/dnd_legacy_light.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_root_lost_320_dark | `goldens/dnd_root_lost_320_dark.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_root_lost_320_light | `goldens/dnd_root_lost_320_light.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_root_lost_dark | `goldens/dnd_root_lost_dark.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_root_lost_light | `goldens/dnd_root_lost_light.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_root_notice_dark | `goldens/dnd_root_notice_dark.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_root_notice_light | `goldens/dnd_root_notice_light.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_root_open_dark | `goldens/dnd_root_open_dark.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_root_open_light | `goldens/dnd_root_open_light.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_root_waiting_dark | `goldens/dnd_root_waiting_dark.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_root_waiting_light | `goldens/dnd_root_waiting_light.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_sui_grant_320_dark | `goldens/dnd_sui_grant_320_dark.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_sui_grant_320_light | `goldens/dnd_sui_grant_320_light.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_sui_grant_dark | `goldens/dnd_sui_grant_dark.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_sui_grant_light | `goldens/dnd_sui_grant_light.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_sui_in_use_320_dark | `goldens/dnd_sui_in_use_320_dark.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_sui_in_use_320_light | `goldens/dnd_sui_in_use_320_light.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_sui_in_use_dark | `goldens/dnd_sui_in_use_dark.png` |
| `test/phone/dnd_mode_golden_test.dart` | dnd_sui_in_use_light | `goldens/dnd_sui_in_use_light.png` |
| `test/phone/dnd_mode_golden_test.dart` | en_dnd_keep_root_320_dark | `goldens/en_dnd_keep_root_320_dark.png` |
| `test/phone/dnd_mode_golden_test.dart` | en_dnd_keep_root_320_light | `goldens/en_dnd_keep_root_320_light.png` |
| `test/phone/dnd_mode_golden_test.dart` | en_dnd_sui_in_use_320_dark | `goldens/en_dnd_sui_in_use_320_dark.png` |
| `test/phone/dnd_mode_golden_test.dart` | en_dnd_sui_in_use_320_light | `goldens/en_dnd_sui_in_use_320_light.png` |
| `test/phone/phone_floating_bar_test.dart` | golden en_phone_floating_bar (dark) | `goldens/en_phone_floating_bar_dark.png` |
| `test/phone/phone_floating_bar_test.dart` | golden en_phone_floating_bar (light) | `goldens/en_phone_floating_bar_light.png` |
| `test/phone/phone_floating_bar_test.dart` | golden phone_floating_bar (dark) | `goldens/phone_floating_bar_dark.png` |
| `test/phone/phone_floating_bar_test.dart` | golden phone_floating_bar (light) | `goldens/phone_floating_bar_light.png` |
| `test/phone/phone_golden_test.dart` | a11y_restore (dark) | `goldens/a11y_restore_dark.png` |
| `test/phone/phone_golden_test.dart` | a11y_restore (light) | `goldens/a11y_restore_light.png` |
| `test/phone/phone_golden_test.dart` | en_phone_unlock_confirm_full (dark) | `goldens/en_phone_unlock_confirm_full_dark.png` |
| `test/phone/phone_golden_test.dart` | en_phone_unlock_confirm_full (light) | `goldens/en_phone_unlock_confirm_full_light.png` |
| `test/phone/phone_golden_test.dart` | en_phone_unlocks (dark) | `goldens/en_phone_unlocks_dark.png` |
| `test/phone/phone_golden_test.dart` | en_phone_unlocks (light) | `goldens/en_phone_unlocks_light.png` |
| `test/phone/phone_golden_test.dart` | phone_app_rules (dark) | `goldens/phone_app_rules_dark.png` |
| `test/phone/phone_golden_test.dart` | phone_app_rules (light) | `goldens/phone_app_rules_light.png` |
| `test/phone/phone_golden_test.dart` | phone_confirm_mode (dark) | `goldens/phone_confirm_mode_dark.png` |
| `test/phone/phone_golden_test.dart` | phone_confirm_mode (light) | `goldens/phone_confirm_mode_light.png` |
| `test/phone/phone_golden_test.dart` | phone_disclosure (dark) | `goldens/phone_disclosure_dark.png` |
| `test/phone/phone_golden_test.dart` | phone_disclosure (light) | `goldens/phone_disclosure_light.png` |
| `test/phone/phone_golden_test.dart` | phone_main (dark) | `goldens/phone_main_dark.png` |
| `test/phone/phone_golden_test.dart` | phone_main (light) | `goldens/phone_main_light.png` |
| `test/phone/phone_golden_test.dart` | phone_off (dark) | `goldens/phone_off_dark.png` |
| `test/phone/phone_golden_test.dart` | phone_off (light) | `goldens/phone_off_light.png` |
| `test/phone/phone_golden_test.dart` | phone_restricted_guide (dark) | `goldens/phone_restricted_guide_dark.png` |
| `test/phone/phone_golden_test.dart` | phone_restricted_guide (light) | `goldens/phone_restricted_guide_light.png` |
| `test/phone/phone_golden_test.dart` | phone_unlock_confirm (dark) | `goldens/phone_unlock_confirm_dark.png` |
| `test/phone/phone_golden_test.dart` | phone_unlock_confirm (light) | `goldens/phone_unlock_confirm_light.png` |
| `test/phone/phone_golden_test.dart` | phone_unlock_confirm_full (dark) | `goldens/phone_unlock_confirm_full_dark.png` |
| `test/phone/phone_golden_test.dart` | phone_unlock_confirm_full (light) | `goldens/phone_unlock_confirm_full_light.png` |
| `test/phone/phone_golden_test.dart` | phone_unlock_holding (dark) | `goldens/phone_unlock_holding_dark.png` |
| `test/phone/phone_golden_test.dart` | phone_unlock_holding (light) | `goldens/phone_unlock_holding_light.png` |
| `test/phone/phone_golden_test.dart` | phone_unlocked_main (dark) | `goldens/phone_unlocked_main_dark.png` |
| `test/phone/phone_golden_test.dart` | phone_unlocked_main (light) | `goldens/phone_unlocked_main_light.png` |
| `test/phone/phone_golden_test.dart` | phone_unlocks (dark) | `goldens/phone_unlocks_dark.png` |
| `test/phone/phone_golden_test.dart` | phone_unlocks (light) | `goldens/phone_unlocks_light.png` |
| `test/phone/phone_golden_test.dart` | phone_unlocks_on (dark) | `goldens/phone_unlocks_on_dark.png` |
| `test/phone/phone_golden_test.dart` | phone_unlocks_on (light) | `goldens/phone_unlocks_on_light.png` |
| `test/plugin_config/plugin_config_golden_test.dart` | plugin_config_advanced (dark) | `goldens/plugin_config_advanced_dark.png` |
| `test/plugin_config/plugin_config_golden_test.dart` | plugin_config_advanced (light) | `goldens/plugin_config_advanced_light.png` |
| `test/plugin_config/plugin_config_golden_test.dart` | plugin_config_bundle_sheet (dark) | `goldens/plugin_config_bundle_sheet_dark.png` |
| `test/plugin_config/plugin_config_golden_test.dart` | plugin_config_bundle_sheet (light) | `goldens/plugin_config_bundle_sheet_light.png` |
| `test/plugin_config/plugin_config_golden_test.dart` | plugin_config_failed (dark) | `goldens/plugin_config_failed_dark.png` |
| `test/plugin_config/plugin_config_golden_test.dart` | plugin_config_failed (light) | `goldens/plugin_config_failed_light.png` |
| `test/plugin_config/plugin_config_golden_test.dart` | plugin_config_fixed (dark) | `goldens/plugin_config_fixed_dark.png` |
| `test/plugin_config/plugin_config_golden_test.dart` | plugin_config_fixed (light) | `goldens/plugin_config_fixed_light.png` |
| `test/plugin_config/plugin_config_golden_test.dart` | plugin_config_hub_r7 (dark) | `goldens/plugin_config_hub_r7_dark.png` |
| `test/plugin_config/plugin_config_golden_test.dart` | plugin_config_hub_r7 (light) | `goldens/plugin_config_hub_r7_light.png` |
| `test/plugin_config/plugin_config_golden_test.dart` | plugin_config_reloading (dark) | `goldens/plugin_config_reloading_dark.png` |
| `test/plugin_config/plugin_config_golden_test.dart` | plugin_config_reloading (light) | `goldens/plugin_config_reloading_light.png` |
| `test/plugin_config/plugin_config_golden_test.dart` | plugin_config_search (dark) | `goldens/plugin_config_search_dark.png` |
| `test/plugin_config/plugin_config_golden_test.dart` | plugin_config_search (light) | `goldens/plugin_config_search_light.png` |
| `test/plugin_config/plugin_config_golden_test.dart` | plugin_config_staged (dark) | `goldens/plugin_config_staged_dark.png` |
| `test/plugin_config/plugin_config_golden_test.dart` | plugin_config_staged (light) | `goldens/plugin_config_staged_light.png` |
| `test/plugin_config/plugin_config_golden_test.dart` | plugin_config_voice (dark) | `goldens/plugin_config_voice_dark.png` |
| `test/plugin_config/plugin_config_golden_test.dart` | plugin_config_voice (light) | `goldens/plugin_config_voice_light.png` |
| `test/plugin_config/plugin_config_golden_test.dart` | plugin_config_web (dark) | `goldens/plugin_config_web_dark.png` |
| `test/plugin_config/plugin_config_golden_test.dart` | plugin_config_web (light) | `goldens/plugin_config_web_light.png` |
| `test/plugins/market_official_golden_test.dart` | official detail dark | `goldens/market_official_detail_dark.png` |
| `test/plugins/market_official_golden_test.dart` | official detail light | `goldens/market_official_detail_light.png` |
| `test/plugins/market_official_golden_test.dart` | official market sections dark | `goldens/market_official_dark.png` |
| `test/plugins/market_official_golden_test.dart` | official market sections light | `goldens/market_official_light.png` |
| `test/plugins/native/chat_plugins_sheet_test.dart` | sheet golden dark | `goldens/chat_plugins_sheet_dark.png` |
| `test/plugins/native/chat_plugins_sheet_test.dart` | sheet golden light | `goldens/chat_plugins_sheet_light.png` |
| `test/plugins/native/native_files_golden_test.dart` | files entry at 320dp and 2x text (en_dark_ready) | `goldens/files_en_dark_ready.png` |
| `test/plugins/native/native_files_golden_test.dart` | files entry at 320dp and 2x text (en_dark_unavailable) | `goldens/files_en_dark_unavailable.png` |
| `test/plugins/native/native_files_golden_test.dart` | files entry at 320dp and 2x text (en_light_ready) | `goldens/files_en_light_ready.png` |
| `test/plugins/native/native_files_golden_test.dart` | files entry at 320dp and 2x text (en_light_unavailable) | `goldens/files_en_light_unavailable.png` |
| `test/plugins/native/native_files_golden_test.dart` | files entry at 320dp and 2x text (zh_dark_ready) | `goldens/files_zh_dark_ready.png` |
| `test/plugins/native/native_files_golden_test.dart` | files entry at 320dp and 2x text (zh_dark_unavailable) | `goldens/files_zh_dark_unavailable.png` |
| `test/plugins/native/native_files_golden_test.dart` | files entry at 320dp and 2x text (zh_light_ready) | `goldens/files_zh_light_ready.png` |
| `test/plugins/native/native_files_golden_test.dart` | files entry at 320dp and 2x text (zh_light_unavailable) | `goldens/files_zh_light_unavailable.png` |
| `test/plugins/native/native_slots_golden_test.dart` | a native panel page (en_dark) | `goldens/panel_page_en_dark.png` |
| `test/plugins/native/native_slots_golden_test.dart` | a native panel page (en_light) | `goldens/panel_page_en_light.png` |
| `test/plugins/native/native_slots_golden_test.dart` | a native panel page (zh_dark) | `goldens/panel_page_zh_dark.png` |
| `test/plugins/native/native_slots_golden_test.dart` | a native panel page (zh_light) | `goldens/panel_page_zh_light.png` |
| `test/plugins/native/native_slots_golden_test.dart` | a reply menu with a plugin group (en_dark) | `goldens/message_menu_en_dark.png` |
| `test/plugins/native/native_slots_golden_test.dart` | a reply menu with a plugin group (en_light) | `goldens/message_menu_en_light.png` |
| `test/plugins/native/native_slots_golden_test.dart` | a reply menu with a plugin group (zh_dark) | `goldens/message_menu_zh_dark.png` |
| `test/plugins/native/native_slots_golden_test.dart` | a reply menu with a plugin group (zh_light) | `goldens/message_menu_zh_light.png` |
| `test/plugins/native/native_slots_golden_test.dart` | the bar above the composer (en_dark) | `goldens/composer_bar_en_dark.png` |
| `test/plugins/native/native_slots_golden_test.dart` | the bar above the composer (en_light) | `goldens/composer_bar_en_light.png` |
| `test/plugins/native/native_slots_golden_test.dart` | the bar above the composer (zh_dark) | `goldens/composer_bar_zh_dark.png` |
| `test/plugins/native/native_slots_golden_test.dart` | the bar above the composer (zh_light) | `goldens/composer_bar_zh_light.png` |
| `test/plugins/native/native_slots_golden_test.dart` | the plugin native settings (en_dark) | `goldens/settings_en_dark.png` |
| `test/plugins/native/native_slots_golden_test.dart` | the plugin native settings (en_light) | `goldens/settings_en_light.png` |
| `test/plugins/native/native_slots_golden_test.dart` | the plugin native settings (zh_dark) | `goldens/settings_zh_dark.png` |
| `test/plugins/native/native_slots_golden_test.dart` | the plugin native settings (zh_light) | `goldens/settings_zh_light.png` |
| `test/plugins/native/native_slots_golden_test.dart` | 对话详情 › 插件 with one native panel (en_dark) | `goldens/session_tab_en_dark.png` |
| `test/plugins/native/native_slots_golden_test.dart` | 对话详情 › 插件 with one native panel (en_light) | `goldens/session_tab_en_light.png` |
| `test/plugins/native/native_slots_golden_test.dart` | 对话详情 › 插件 with one native panel (zh_dark) | `goldens/session_tab_zh_dark.png` |
| `test/plugins/native/native_slots_golden_test.dart` | 对话详情 › 插件 with one native panel (zh_light) | `goldens/session_tab_zh_light.png` |
| `test/plugins/plugin_load_status_widget_test.dart` | golden load diagnostics (en_dark) | `goldens/plugin_load_en_dark.png` |
| `test/plugins/plugin_load_status_widget_test.dart` | golden load diagnostics (en_light) | `goldens/plugin_load_en_light.png` |
| `test/plugins/plugin_load_status_widget_test.dart` | golden load diagnostics (zh_dark) | `goldens/plugin_load_zh_dark.png` |
| `test/plugins/plugin_load_status_widget_test.dart` | golden load diagnostics (zh_light) | `goldens/plugin_load_zh_light.png` |
| `test/plugins/plugin_reload_widget_test.dart` | golden local reload confirmation (en_dark) | `goldens/plugin_reload_en_dark.png` |
| `test/plugins/plugin_reload_widget_test.dart` | golden local reload confirmation (en_light) | `goldens/plugin_reload_en_light.png` |
| `test/plugins/plugin_reload_widget_test.dart` | golden local reload confirmation (zh_dark) | `goldens/plugin_reload_zh_dark.png` |
| `test/plugins/plugin_reload_widget_test.dart` | golden local reload confirmation (zh_light) | `goldens/plugin_reload_zh_light.png` |
| `test/plugins/plugins_golden_test.dart` | goldens (dark) detail sheet | `goldens/plugins_detail_dark.png` |
| `test/plugins/plugins_golden_test.dart` | goldens (dark) installed | `goldens/plugins_installed_dark.png` |
| `test/plugins/plugins_golden_test.dart` | goldens (dark) market | `goldens/plugins_market_dark.png` |
| `test/plugins/plugins_golden_test.dart` | goldens (dark) uninstall undo | `goldens/plugins_uninstall_undo_dark.png` |
| `test/plugins/plugins_golden_test.dart` | goldens (light) detail sheet | `goldens/plugins_detail_light.png` |
| `test/plugins/plugins_golden_test.dart` | goldens (light) installed | `goldens/plugins_installed_light.png` |
| `test/plugins/plugins_golden_test.dart` | goldens (light) market | `goldens/plugins_market_light.png` |
| `test/plugins/plugins_golden_test.dart` | goldens (light) uninstall undo | `goldens/plugins_uninstall_undo_light.png` |
| `test/plugins/seats/plugin_web_places_test.dart` | section golden (dark) | `goldens/plugin_web_places_dark.png` |
| `test/plugins/seats/plugin_web_places_test.dart` | section golden (light) | `goldens/plugin_web_places_light.png` |
| `test/plugins/seats/seats_pages_test.dart` | goldens Cordis: the interactive region over the actions (dark) | `goldens/seat_cordis_sheet_dark.png` |
| `test/plugins/seats/seats_pages_test.dart` | goldens Cordis: the interactive region over the actions (light) | `goldens/seat_cordis_sheet_light.png` |
| `test/plugins/seats/seats_pages_test.dart` | goldens a plugin page that only opens in DSH Web (dark) | `goldens/seat_web_page_dark.png` |
| `test/plugins/seats/seats_pages_test.dart` | goldens a plugin page that only opens in DSH Web (light) | `goldens/seat_web_page_light.png` |
| `test/plugins/seats/seats_pages_test.dart` | goldens a plugin page with its island (dark) | `goldens/seat_island_page_dark.png` |
| `test/plugins/seats/seats_pages_test.dart` | goldens a plugin page with its island (light) | `goldens/seat_island_page_light.png` |
| `test/plugins/seats/seats_pages_test.dart` | goldens plugin detail: config only in DSH Web (dark) | `goldens/seat_bundle_web_dark.png` |
| `test/plugins/seats/seats_pages_test.dart` | goldens plugin detail: config only in DSH Web (light) | `goldens/seat_bundle_web_light.png` |
| `test/plugins/seats/seats_pages_test.dart` | goldens settings hub: the plugins' sections under 插件 (dark) | `goldens/seat_settings_dark.png` |
| `test/plugins/seats/seats_pages_test.dart` | goldens settings hub: the plugins' sections under 插件 (light) | `goldens/seat_settings_light.png` |
| `test/plugins/seats/seats_pages_test.dart` | goldens 全部功能: plugin panels in 插件 (dark) | `goldens/seat_all_features_dark.png` |
| `test/plugins/seats/seats_pages_test.dart` | goldens 全部功能: plugin panels in 插件 (light) | `goldens/seat_all_features_light.png` |
| `test/plugins/seats/seats_pages_test.dart` | goldens 对话详情: the 插件 tab (dark) | `goldens/seat_session_plugins_dark.png` |
| `test/plugins/seats/seats_pages_test.dart` | goldens 对话详情: the 插件 tab (light) | `goldens/seat_session_plugins_light.png` |
| `test/plugins/view/plugin_card_fold_test.dart` | folded turns with a plugin card (dark) | `goldens/plugin_card_folded_dark.png` |
| `test/plugins/view/plugin_card_fold_test.dart` | folded turns with a plugin card (light) | `goldens/plugin_card_folded_light.png` |
| `test/plugins/view/plugin_controls_golden_test.dart` | v2 controls inputs dark | `goldens/plugin_controls_inputs_dark.png` |
| `test/plugins/view/plugin_controls_golden_test.dart` | v2 controls inputs light | `goldens/plugin_controls_inputs_light.png` |
| `test/plugins/view/plugin_controls_golden_test.dart` | v2 controls structure dark | `goldens/plugin_controls_structure_dark.png` |
| `test/plugins/view/plugin_controls_golden_test.dart` | v2 controls structure light | `goldens/plugin_controls_structure_light.png` |
| `test/plugins/view/plugin_controls_golden_test.dart` | v2 narrow large text | `goldens/plugin_controls_narrow_large.png` |
| `test/plugins/view/plugin_view_app_accent_test.dart` | golden follows 黛青 (dark) | `goldens/plugin_view_app_accent_dark.png` |
| `test/plugins/view/plugin_view_app_accent_test.dart` | golden follows 黛青 (light) | `goldens/plugin_view_app_accent_light.png` |
| `test/plugins/view/plugin_view_figures_test.dart` | golden empty dark | `goldens/plugin_view_empty_dark.png` |
| `test/plugins/view/plugin_view_figures_test.dart` | golden empty light | `goldens/plugin_view_empty_light.png` |
| `test/plugins/view/plugin_view_figures_test.dart` | golden figures 320 at 2× text | `goldens/plugin_view_figures_narrow_large.png` |
| `test/plugins/view/plugin_view_figures_test.dart` | golden figures dark | `goldens/plugin_view_figures_dark.png` |
| `test/plugins/view/plugin_view_figures_test.dart` | golden figures light | `goldens/plugin_view_figures_light.png` |
| `test/plugins/view/plugin_view_golden_test.dart` | plugin view blocks (dark) | `goldens/plugin_view_blocks_dark.png` |
| `test/plugins/view/plugin_view_golden_test.dart` | plugin view blocks (light) | `goldens/plugin_view_blocks_light.png` |
| `test/plugins/view/plugin_view_golden_test.dart` | plugin view panel (dark) | `goldens/plugin_view_panel_dark.png` |
| `test/plugins/view/plugin_view_golden_test.dart` | plugin view panel (light) | `goldens/plugin_view_panel_light.png` |
| `test/plugins/view/plugin_view_golden_test.dart` | plugin view states (dark) | `goldens/plugin_view_states_dark.png` |
| `test/plugins/view/plugin_view_golden_test.dart` | plugin view states (light) | `goldens/plugin_view_states_light.png` |
| `test/plugins/view/plugin_view_golden_test.dart` | plugin views (en) | `goldens/en_plugin_view_light.png` |
| `test/plugins/view/plugin_view_golden_test.dart` | tool card (en) | `goldens/en_plugin_toolcard_light.png` |
| `test/plugins/view/plugin_view_golden_test.dart` | tool cards (dark) | `goldens/plugin_toolcard_dark.png` |
| `test/plugins/view/plugin_view_golden_test.dart` | tool cards (light) | `goldens/plugin_toolcard_light.png` |
| `test/plugins/view/plugin_view_styles_golden_test.dart` | v2 style gallery dark narrow_large | `goldens/plugin_view_styles_dark_narrow_large.png` |
| `test/plugins/view/plugin_view_styles_golden_test.dart` | v2 style gallery dark phone | `goldens/plugin_view_styles_dark_phone.png` |
| `test/plugins/view/plugin_view_styles_golden_test.dart` | v2 style gallery light narrow_large | `goldens/plugin_view_styles_light_narrow_large.png` |
| `test/plugins/view/plugin_view_styles_golden_test.dart` | v2 style gallery light phone | `goldens/plugin_view_styles_light_phone.png` |
| `test/providers/provider_model_test.dart` | golden provider_model (dark) | `goldens/provider_model_dark.png` |
| `test/providers/provider_model_test.dart` | golden provider_model (en) | `goldens/en_provider_model_light.png` |
| `test/providers/provider_model_test.dart` | golden provider_model (light) | `goldens/provider_model_light.png` |
| `test/providers/providers_golden_test.dart` | provider_detail (dark) | `goldens/provider_detail_dark.png` |
| `test/providers/providers_golden_test.dart` | provider_detail (light) | `goldens/provider_detail_light.png` |
| `test/providers/providers_golden_test.dart` | provider_detail_missing_key (dark) | `goldens/provider_detail_missing_key_dark.png` |
| `test/providers/providers_golden_test.dart` | provider_detail_missing_key (light) | `goldens/provider_detail_missing_key_light.png` |
| `test/providers/providers_golden_test.dart` | provider_form_errors (dark) | `goldens/provider_form_errors_dark.png` |
| `test/providers/providers_golden_test.dart` | provider_form_errors (light) | `goldens/provider_form_errors_light.png` |
| `test/providers/providers_golden_test.dart` | provider_form_filled (dark) | `goldens/provider_form_filled_dark.png` |
| `test/providers/providers_golden_test.dart` | provider_form_filled (light) | `goldens/provider_form_filled_light.png` |
| `test/providers/providers_golden_test.dart` | provider_picker (dark) | `goldens/provider_picker_dark.png` |
| `test/providers/providers_golden_test.dart` | provider_picker (light) | `goldens/provider_picker_light.png` |
| `test/providers/providers_golden_test.dart` | providers_list (dark) | `goldens/providers_list_dark.png` |
| `test/providers/providers_golden_test.dart` | providers_list (light) | `goldens/providers_list_light.png` |
| `test/providers/providers_golden_test.dart` | providers_list_empty (dark) | `goldens/providers_list_empty_dark.png` |
| `test/providers/providers_golden_test.dart` | providers_list_empty (light) | `goldens/providers_list_empty_light.png` |
| `test/providers/providers_golden_test.dart` | subscription_page (dark) | `goldens/subscription_page_dark.png` |
| `test/providers/providers_golden_test.dart` | subscription_page (light) | `goldens/subscription_page_light.png` |
| `test/providers/providers_golden_test.dart` | subscription_page_models_failed (dark) | `goldens/subscription_page_models_failed_dark.png` |
| `test/providers/providers_golden_test.dart` | subscription_page_models_failed (light) | `goldens/subscription_page_models_failed_light.png` |
| `test/providers/providers_golden_test.dart` | subscription_sheet_device (dark) | `goldens/subscription_sheet_device_dark.png` |
| `test/providers/providers_golden_test.dart` | subscription_sheet_device (light) | `goldens/subscription_sheet_device_light.png` |
| `test/providers/providers_golden_test.dart` | subscription_sheet_open (dark) | `goldens/subscription_sheet_open_dark.png` |
| `test/providers/providers_golden_test.dart` | subscription_sheet_open (light) | `goldens/subscription_sheet_open_light.png` |
| `test/providers/providers_golden_test.dart` | subscription_sheet_prompt (dark) | `goldens/subscription_sheet_prompt_dark.png` |
| `test/providers/providers_golden_test.dart` | subscription_sheet_prompt (light) | `goldens/subscription_sheet_prompt_light.png` |
| `test/remote/remote_golden_test.dart` | drawer_ssh (dark) | `goldens/drawer_ssh_dark.png` |
| `test/remote/remote_golden_test.dart` | drawer_ssh (light) | `goldens/drawer_ssh_light.png` |
| `test/remote/remote_golden_test.dart` | drawer_ssh_reconnecting (dark) | `goldens/drawer_ssh_reconnecting_dark.png` |
| `test/remote/remote_golden_test.dart` | drawer_ssh_reconnecting (light) | `goldens/drawer_ssh_reconnecting_light.png` |
| `test/remote/remote_golden_test.dart` | host_key_dialog (dark) | `goldens/host_key_dialog_dark.png` |
| `test/remote/remote_golden_test.dart` | host_key_dialog (light) | `goldens/host_key_dialog_light.png` |
| `test/remote/remote_golden_test.dart` | host_sheet (dark) | `goldens/host_sheet_dark.png` |
| `test/remote/remote_golden_test.dart` | host_sheet (light) | `goldens/host_sheet_light.png` |
| `test/remote/remote_golden_test.dart` | remote_connected_lan (dark) | `goldens/remote_connected_lan_dark.png` |
| `test/remote/remote_golden_test.dart` | remote_connected_lan (light) | `goldens/remote_connected_lan_light.png` |
| `test/remote/remote_golden_test.dart` | remote_key_mismatch (dark) | `goldens/remote_key_mismatch_dark.png` |
| `test/remote/remote_golden_test.dart` | remote_key_mismatch (light) | `goldens/remote_key_mismatch_light.png` |
| `test/remote/remote_golden_test.dart` | remote_network_details (dark) | `goldens/remote_network_details_dark.png` |
| `test/remote/remote_golden_test.dart` | remote_network_details (light) | `goldens/remote_network_details_light.png` |
| `test/remote/remote_golden_test.dart` | remote_relay_pending (dark) | `goldens/remote_relay_pending_dark.png` |
| `test/remote/remote_golden_test.dart` | remote_relay_pending (light) | `goldens/remote_relay_pending_light.png` |
| `test/remote/remote_golden_test.dart` | remote_signed_in (dark) | `goldens/remote_signed_in_dark.png` |
| `test/remote/remote_golden_test.dart` | remote_signed_in (light) | `goldens/remote_signed_in_light.png` |
| `test/remote/remote_golden_test.dart` | remote_signed_out (dark) | `goldens/remote_signed_out_dark.png` |
| `test/remote/remote_golden_test.dart` | remote_signed_out (light) | `goldens/remote_signed_out_light.png` |
| `test/remote/remote_golden_test.dart` | ssh_form_failed (dark) | `goldens/ssh_form_failed_dark.png` |
| `test/remote/remote_golden_test.dart` | ssh_form_failed (light) | `goldens/ssh_form_failed_light.png` |
| `test/remote/remote_golden_test.dart` | ssh_form_new (dark) | `goldens/ssh_form_new_dark.png` |
| `test/remote/remote_golden_test.dart` | ssh_form_new (light) | `goldens/ssh_form_new_light.png` |
| `test/remote/remote_golden_test.dart` | ssh_form_testing (dark) | `goldens/ssh_form_testing_dark.png` |
| `test/remote/remote_golden_test.dart` | ssh_form_testing (light) | `goldens/ssh_form_testing_light.png` |
| `test/replay/replay_page_test.dart` | finished replay golden (dark) | `goldens/replay_end_dark.png` |
| `test/replay/replay_page_test.dart` | finished replay golden (light) | `goldens/replay_end_light.png` |
| `test/replay/replay_page_test.dart` | playing replay golden (dark) | `goldens/replay_playing_dark.png` |
| `test/replay/replay_page_test.dart` | playing replay golden (light) | `goldens/replay_playing_light.png` |
| `test/safe_mode/safe_mode_widgets_test.dart` | goldens banner_safe_mode (dark) | `goldens/banner_safe_mode_dark.png` |
| `test/safe_mode/safe_mode_widgets_test.dart` | goldens banner_safe_mode (light) | `goldens/banner_safe_mode_light.png` |
| `test/safe_mode/safe_mode_widgets_test.dart` | goldens engine_failed (dark) | `goldens/engine_failed_dark.png` |
| `test/safe_mode/safe_mode_widgets_test.dart` | goldens engine_failed (light) | `goldens/engine_failed_light.png` |
| `test/safe_mode/safe_mode_widgets_test.dart` | goldens engine_safe_mode (dark) | `goldens/engine_safe_mode_dark.png` |
| `test/safe_mode/safe_mode_widgets_test.dart` | goldens engine_safe_mode (light) | `goldens/engine_safe_mode_light.png` |
| `test/search/session_search_golden_test.dart` | session_search_empty (dark) | `goldens/session_search_empty_dark.png` |
| `test/search/session_search_golden_test.dart` | session_search_empty (light) | `goldens/session_search_empty_light.png` |
| `test/search/session_search_golden_test.dart` | session_search_results (dark) | `goldens/session_search_results_dark.png` |
| `test/search/session_search_golden_test.dart` | session_search_results (light) | `goldens/session_search_results_light.png` |
| `test/session/session_detail_test.dart` | goldens (dark) 上下文 | `goldens/session_context_dark.png` |
| `test/session/session_detail_test.dart` | goldens (dark) 改动 | `goldens/session_changes_dark.png` |
| `test/session/session_detail_test.dart` | goldens (dark) 文件 | `goldens/session_files_dark.png` |
| `test/session/session_detail_test.dart` | goldens (dark) 轨迹 | `goldens/session_trajectory_dark.png` |
| `test/session/session_detail_test.dart` | goldens (dark) 进度 | `goldens/session_progress_dark.png` |
| `test/session/session_detail_test.dart` | goldens (light) 上下文 | `goldens/session_context_light.png` |
| `test/session/session_detail_test.dart` | goldens (light) 改动 | `goldens/session_changes_light.png` |
| `test/session/session_detail_test.dart` | goldens (light) 文件 | `goldens/session_files_light.png` |
| `test/session/session_detail_test.dart` | goldens (light) 轨迹 | `goldens/session_trajectory_light.png` |
| `test/session/session_detail_test.dart` | goldens (light) 进度 | `goldens/session_progress_light.png` |
| `test/settings/app_icon_picker_test.dart` | app_icon_picker (dark) | `goldens/app_icon_picker_dark.png` |
| `test/settings/app_icon_picker_test.dart` | app_icon_picker (light) | `goldens/app_icon_picker_light.png` |
| `test/settings/appearance_page_test.dart` | golden appearance (dark) | `goldens/appearance_dark.png` |
| `test/settings/appearance_page_test.dart` | golden appearance (en) | `goldens/en_appearance_light.png` |
| `test/settings/appearance_page_test.dart` | golden appearance (light) | `goldens/appearance_light.png` |
| `test/settings/appearance_page_test.dart` | golden appearance_custom (dark) | `goldens/appearance_custom_dark.png` |
| `test/settings/appearance_page_test.dart` | golden appearance_custom (light) | `goldens/appearance_custom_light.png` |
| `test/settings/background_guide_test.dart` | background_guide_vivo (dark) | `goldens/background_guide_vivo_dark.png` |
| `test/settings/background_guide_test.dart` | background_guide_vivo (light) | `goldens/background_guide_vivo_light.png` |
| `test/settings/icon_shortcut_sheet_test.dart` | sheet golden (dark) | `goldens/icon_shortcut_sheet_dark.png` |
| `test/settings/icon_shortcut_sheet_test.dart` | sheet golden (light) | `goldens/icon_shortcut_sheet_light.png` |
| `test/settings/launch_screen_section_test.dart` | golden: custom center (dark) | `goldens/launch_section_center_dark.png` |
| `test/settings/launch_screen_section_test.dart` | golden: custom center (light) | `goldens/launch_section_center_light.png` |
| `test/settings/launch_screen_section_test.dart` | golden: custom fill (dark) | `goldens/launch_section_fill_dark.png` |
| `test/settings/launch_screen_section_test.dart` | golden: custom fill (light) | `goldens/launch_section_fill_light.png` |
| `test/settings/launch_screen_section_test.dart` | golden: default (dark) | `goldens/launch_section_default_dark.png` |
| `test/settings/launch_screen_section_test.dart` | golden: default (light) | `goldens/launch_section_default_light.png` |
| `test/settings/search/settings_search_golden_test.dart` | settings_search_empty (dark) | `goldens/settings_search_empty_dark.png` |
| `test/settings/search/settings_search_golden_test.dart` | settings_search_empty (light) | `goldens/settings_search_empty_light.png` |
| `test/settings/search/settings_search_golden_test.dart` | settings_search_idle (dark) | `goldens/settings_search_idle_dark.png` |
| `test/settings/search/settings_search_golden_test.dart` | settings_search_idle (light) | `goldens/settings_search_idle_light.png` |
| `test/settings/search/settings_search_golden_test.dart` | settings_search_results (dark) | `goldens/settings_search_results_dark.png` |
| `test/settings/search/settings_search_golden_test.dart` | settings_search_results (light) | `goldens/settings_search_results_light.png` |
| `test/settings/search/settings_search_golden_test.dart` | settings_search_results_large_text (light) | `goldens/settings_search_results_large_text_light.png` |
| `test/settings/search/settings_search_golden_test.dart` | settings_search_results_narrow (light) | `goldens/settings_search_results_narrow_light.png` |
| `test/settings/settings_ia_golden_test.dart` | about (dark) | `goldens/about_dark.png` |
| `test/settings/settings_ia_golden_test.dart` | about (light) | `goldens/about_light.png` |
| `test/settings/settings_ia_golden_test.dart` | interface (dark) | `goldens/interface_dark.png` |
| `test/settings/settings_ia_golden_test.dart` | interface (light) | `goldens/interface_light.png` |
| `test/settings/settings_ia_golden_test.dart` | personalization (dark) | `goldens/personalization_dark.png` |
| `test/settings/settings_ia_golden_test.dart` | personalization (light) | `goldens/personalization_light.png` |
| `test/settings/settings_ia_golden_test.dart` | privacy (dark) | `goldens/privacy_dark.png` |
| `test/settings/settings_ia_golden_test.dart` | privacy (light) | `goldens/privacy_light.png` |
| `test/settings/settings_ia_golden_test.dart` | settings_hub_full (dark) | `goldens/settings_hub_full_dark.png` |
| `test/settings/settings_ia_golden_test.dart` | settings_hub_full (light) | `goldens/settings_hub_full_light.png` |
| `test/settings/settings_overview_remote_test.dart` | settings_remote_only (dark) | `goldens/settings_remote_only_dark.png` |
| `test/settings/settings_overview_remote_test.dart` | settings_remote_only (light) | `goldens/settings_remote_only_light.png` |
| `test/settings/settings_pages_golden_test.dart` | background_guide (dark) | `goldens/background_guide_dark.png` |
| `test/settings/settings_pages_golden_test.dart` | background_guide (light) | `goldens/background_guide_light.png` |
| `test/settings/settings_pages_golden_test.dart` | diagnostics (dark) | `goldens/diagnostics_dark.png` |
| `test/settings/settings_pages_golden_test.dart` | diagnostics (light) | `goldens/diagnostics_light.png` |
| `test/settings/settings_pages_golden_test.dart` | settings_signed_in (dark) | `goldens/settings_signed_in_dark.png` |
| `test/settings/settings_pages_golden_test.dart` | settings_signed_in (en) | `goldens/en_settings_signed_in_light.png` |
| `test/settings/settings_pages_golden_test.dart` | settings_signed_in (light) | `goldens/settings_signed_in_light.png` |
| `test/settings/voice_model_card_test.dart` | voice_model_absent (dark) | `goldens/voice_model_absent_dark.png` |
| `test/settings/voice_model_card_test.dart` | voice_model_absent (light) | `goldens/voice_model_absent_light.png` |
| `test/settings/voice_model_card_test.dart` | voice_model_downloading (dark) | `goldens/voice_model_downloading_dark.png` |
| `test/settings/voice_model_card_test.dart` | voice_model_downloading (light) | `goldens/voice_model_downloading_light.png` |
| `test/settings/voice_model_card_test.dart` | voice_model_failed (dark) | `goldens/voice_model_failed_dark.png` |
| `test/settings/voice_model_card_test.dart` | voice_model_failed (light) | `goldens/voice_model_failed_light.png` |
| `test/settings/voice_model_card_test.dart` | voice_model_ready (dark) | `goldens/voice_model_ready_dark.png` |
| `test/settings/voice_model_card_test.dart` | voice_model_ready (en) | `goldens/en_voice_model_ready_light.png` |
| `test/settings/voice_model_card_test.dart` | voice_model_ready (light) | `goldens/voice_model_ready_light.png` |
| `test/settings/wallpaper_section_test.dart` | goldens custom (dark) | `goldens/wallpaper_section_custom_dark.png` |
| `test/settings/wallpaper_section_test.dart` | goldens custom (light) | `goldens/wallpaper_section_custom_light.png` |
| `test/settings/wallpaper_section_test.dart` | goldens default (dark) | `goldens/wallpaper_section_default_dark.png` |
| `test/settings/wallpaper_section_test.dart` | goldens default (light) | `goldens/wallpaper_section_default_light.png` |
| `test/share/share_card_golden_test.dart` | file card with its first lines | `goldens/card_file_dark.png` |
| `test/share/share_card_golden_test.dart` | follows the accent colour (card, dusk) | `goldens/card_reply_card_dusk.png` |
| `test/share/share_card_golden_test.dart` | follows the accent colour (glass, turquoise) | `goldens/card_reply_glass_turquoise.png` |
| `test/share/share_card_golden_test.dart` | pictures that cannot be had are quiet tiles, no words | `goldens/card_images_missing_paper.png` |
| `test/share/share_card_golden_test.dart` | pictures: more than four leave 「+N」 on the fourth (dark) | `goldens/card_images_grid_dark.png` |
| `test/share/share_card_golden_test.dart` | pictures: the prompt's above its bubble, the reply's where they stand | `goldens/card_images_light.png` |
| `test/share/share_card_golden_test.dart` | plugin card | `goldens/card_plugin_card.png` |
| `test/share/share_card_golden_test.dart` | plugin card with its own landing link: too long to scan, no QR code (card) | `goldens/card_plugin_link_card.png` |
| `test/share/share_card_golden_test.dart` | plugin card with its own landing link: too long to scan, no QR code (light) | `goldens/card_plugin_link_light.png` |
| `test/share/share_card_golden_test.dart` | reply card (card) | `goldens/card_reply_card.png` |
| `test/share/share_card_golden_test.dart` | reply card (dark) | `goldens/card_reply_dark.png` |
| `test/share/share_card_golden_test.dart` | reply card (glass) | `goldens/card_reply_glass.png` |
| `test/share/share_card_golden_test.dart` | reply card (light) | `goldens/card_reply_light.png` |
| `test/share/share_card_golden_test.dart` | reply card (paper) | `goldens/card_reply_paper.png` |
| `test/share/share_card_golden_test.dart` | several exchanges make a chat-style long image | `goldens/card_rounds_light.png` |
| `test/share/share_panel_test.dart` | golden: the first page (dark) | `goldens/share_panel_dark.png` |
| `test/share/share_panel_test.dart` | golden: the first page (en) | `goldens/en_share_panel_light.png` |
| `test/share/share_panel_test.dart` | golden: the first page (light) | `goldens/share_panel_light.png` |
| `test/share/share_panel_test.dart` | golden: 图片 (dark) | `goldens/share_image_dark.png` |
| `test/share/share_panel_test.dart` | golden: 图片 (light) | `goldens/share_image_light.png` |
| `test/share/share_panel_test.dart` | golden: 文件 | `goldens/share_file_light.png` |
| `test/share/share_panel_test.dart` | golden: 链接 before and after it is made | `goldens/share_link_light.png`, `goldens/share_link_ready_light.png` |
| `test/share/share_picker_test.dart` | picker golden (dark) | `goldens/picker_dark.png` |
| `test/share/share_picker_test.dart` | picker golden (light) | `goldens/picker_light.png` |
| `test/share_code/reply_prefs_test.dart` | reply_prefs_empty (dark) | `goldens/reply_prefs_empty_dark.png` |
| `test/share_code/reply_prefs_test.dart` | reply_prefs_empty (light) | `goldens/reply_prefs_empty_light.png` |
| `test/share_code/reply_prefs_test.dart` | reply_prefs_filled (dark) | `goldens/reply_prefs_filled_dark.png` |
| `test/share_code/reply_prefs_test.dart` | reply_prefs_filled (light) | `goldens/reply_prefs_filled_light.png` |
| `test/share_code/share_code_golden_test.dart` | import_plugin (dark) | `goldens/import_plugin_dark.png` |
| `test/share_code/share_code_golden_test.dart` | import_plugin (light) | `goldens/import_plugin_light.png` |
| `test/share_code/share_code_golden_test.dart` | import_profile (dark) | `goldens/import_profile_dark.png` |
| `test/share_code/share_code_golden_test.dart` | import_profile (light) | `goldens/import_profile_light.png` |
| `test/share_code/share_code_golden_test.dart` | import_profile_done (dark) | `goldens/import_profile_done_dark.png` |
| `test/share_code/share_code_golden_test.dart` | import_profile_done (light) | `goldens/import_profile_done_light.png` |
| `test/share_code/share_code_golden_test.dart` | share_plugin (dark) | `goldens/share_plugin_dark.png` |
| `test/share_code/share_code_golden_test.dart` | share_plugin (light) | `goldens/share_plugin_light.png` |
| `test/share_code/share_code_golden_test.dart` | share_plugin_qr (dark) | `goldens/share_plugin_qr_dark.png` |
| `test/share_code/share_code_golden_test.dart` | share_plugin_qr (light) | `goldens/share_plugin_qr_light.png` |
| `test/share_code/share_code_golden_test.dart` | share_profile_checklist (dark) | `goldens/share_profile_checklist_dark.png` |
| `test/share_code/share_code_golden_test.dart` | share_profile_checklist (light) | `goldens/share_profile_checklist_light.png` |
| `test/share_code/share_code_golden_test.dart` | share_profile_file (dark) | `goldens/share_profile_file_dark.png` |
| `test/share_code/share_code_golden_test.dart` | share_profile_file (light) | `goldens/share_profile_file_light.png` |
| `test/share_code/share_code_golden_test.dart` | share_profile_preview (dark) | `goldens/share_profile_preview_dark.png` |
| `test/share_code/share_code_golden_test.dart` | share_profile_preview (light) | `goldens/share_profile_preview_light.png` |
| `test/share_hosted/hosted_links_page_test.dart` | golden (dark) | `goldens/hosted_links_dark.png` |
| `test/share_hosted/hosted_links_page_test.dart` | golden (light) | `goldens/hosted_links_light.png` |
| `test/shell/adaptive/adaptive_home_test.dart` | goldens (dark) medium_sheet | `goldens/medium_sheet_dark.png` |
| `test/shell/adaptive/adaptive_home_test.dart` | goldens (dark) medium_sheet_full | `goldens/medium_sheet_full_dark.png` |
| `test/shell/adaptive/adaptive_home_test.dart` | goldens (dark) wide_panel | `goldens/wide_panel_dark.png` |
| `test/shell/adaptive/adaptive_home_test.dart` | goldens (dark) wide_sidebar | `goldens/wide_sidebar_dark.png` |
| `test/shell/adaptive/adaptive_home_test.dart` | goldens (light) medium_sheet | `goldens/medium_sheet_light.png` |
| `test/shell/adaptive/adaptive_home_test.dart` | goldens (light) medium_sheet_full | `goldens/medium_sheet_full_light.png` |
| `test/shell/adaptive/adaptive_home_test.dart` | goldens (light) wide_panel | `goldens/wide_panel_light.png` |
| `test/shell/adaptive/adaptive_home_test.dart` | goldens (light) wide_sidebar | `goldens/wide_sidebar_light.png` |
| `test/shell/common_golden_test.dart` | empty_view (dark) | `goldens/empty_view_dark.png` |
| `test/shell/common_golden_test.dart` | empty_view (light) | `goldens/empty_view_light.png` |
| `test/shell/common_golden_test.dart` | page_hero (dark) | `goldens/page_hero_dark.png` |
| `test/shell/common_golden_test.dart` | page_hero (light) | `goldens/page_hero_light.png` |
| `test/shell/common_golden_test.dart` | page_hero_scrolled (dark) | `goldens/page_hero_scrolled_dark.png` |
| `test/shell/common_golden_test.dart` | page_hero_scrolled (light) | `goldens/page_hero_scrolled_light.png` |
| `test/shell/common_golden_test.dart` | page_large_title (dark) | `goldens/page_large_title_dark.png` |
| `test/shell/common_golden_test.dart` | page_large_title (light) | `goldens/page_large_title_light.png` |
| `test/shell/common_golden_test.dart` | sheet_header (dark) | `goldens/sheet_header_dark.png` |
| `test/shell/common_golden_test.dart` | sheet_header (light) | `goldens/sheet_header_light.png` |
| `test/shell/quick_panel_golden_test.dart` | en_quick_panel_320, every destination (dark) | `goldens/en_quick_panel_320_dark.png` |
| `test/shell/quick_panel_golden_test.dart` | en_quick_panel_320, every destination (light) | `goldens/en_quick_panel_320_light.png` |
| `test/shell/quick_panel_golden_test.dart` | en_quick_panel_items_320 (dark) | `goldens/en_quick_panel_items_320_dark.png` |
| `test/shell/quick_panel_golden_test.dart` | en_quick_panel_items_320 (light) | `goldens/en_quick_panel_items_320_light.png` |
| `test/shell/quick_panel_golden_test.dart` | quick_panel (dark) | `goldens/quick_panel_dark.png` |
| `test/shell/quick_panel_golden_test.dart` | quick_panel (light) | `goldens/quick_panel_light.png` |
| `test/shell/quick_panel_golden_test.dart` | quick_panel_320 (dark) | `goldens/quick_panel_320_dark.png` |
| `test/shell/quick_panel_golden_test.dart` | quick_panel_320 (light) | `goldens/quick_panel_320_light.png` |
| `test/shell/quick_panel_golden_test.dart` | quick_panel_items_320 (dark) | `goldens/quick_panel_items_320_dark.png` |
| `test/shell/quick_panel_golden_test.dart` | quick_panel_items_320 (light) | `goldens/quick_panel_items_320_light.png` |
| `test/shell/shell_golden_test.dart` | api_key (dark) | `goldens/api_key_dark.png` |
| `test/shell/shell_golden_test.dart` | api_key (light) | `goldens/api_key_light.png` |
| `test/shell/shell_golden_test.dart` | drawer (dark) | `goldens/drawer_dark.png` |
| `test/shell/shell_golden_test.dart` | drawer (light) | `goldens/drawer_light.png` |
| `test/shell/shell_golden_test.dart` | drawer_stopped (dark) | `goldens/drawer_stopped_dark.png` |
| `test/shell/shell_golden_test.dart` | drawer_stopped (light) | `goldens/drawer_stopped_light.png` |
| `test/shell/shell_golden_test.dart` | engine (dark) | `goldens/engine_dark.png` |
| `test/shell/shell_golden_test.dart` | engine (light) | `goldens/engine_light.png` |
| `test/shell/shell_golden_test.dart` | remote (dark) | `goldens/remote_dark.png` |
| `test/shell/shell_golden_test.dart` | remote (light) | `goldens/remote_light.png` |
| `test/shell/shell_golden_test.dart` | settings (dark) | `goldens/settings_dark.png` |
| `test/shell/shell_golden_test.dart` | settings (light) | `goldens/settings_light.png` |
| `test/shell/shell_golden_test.dart` | settings_appearance (dark) | `goldens/settings_appearance_dark.png` |
| `test/shell/shell_golden_test.dart` | settings_appearance (light) | `goldens/settings_appearance_light.png` |
| `test/shell/shell_golden_test.dart` | settings_appearance_large_text (dark) | `goldens/settings_appearance_large_text_dark.png` |
| `test/shell/shell_golden_test.dart` | settings_appearance_large_text (light) | `goldens/settings_appearance_large_text_light.png` |
| `test/shell/shell_golden_test.dart` | settings_bottom (dark) | `goldens/settings_bottom_dark.png` |
| `test/shell/shell_golden_test.dart` | settings_bottom (light) | `goldens/settings_bottom_light.png` |
| `test/shell/shell_golden_test.dart` | setup_40 (dark) | `goldens/setup_40_dark.png` |
| `test/shell/shell_golden_test.dart` | setup_40 (light) | `goldens/setup_40_light.png` |
| `test/shell/shell_golden_test.dart` | setup_error (dark) | `goldens/setup_error_dark.png` |
| `test/shell/shell_golden_test.dart` | setup_error (light) | `goldens/setup_error_light.png` |
| `test/shell/shell_golden_test.dart` | web_offline (dark) | `goldens/web_offline_dark.png` |
| `test/shell/shell_golden_test.dart` | web_offline (light) | `goldens/web_offline_light.png` |
| `test/shell/shell_golden_test.dart` | welcome (dark) | `goldens/welcome_dark.png` |
| `test/shell/shell_golden_test.dart` | welcome (light) | `goldens/welcome_light.png` |
| `test/star/star_prompt_test.dart` | goldens the dialog (dark) | `goldens/star_prompt_dark.png` |
| `test/star/star_prompt_test.dart` | goldens the dialog (light) | `goldens/star_prompt_light.png` |
| `test/system_entry/launcher_icons_golden_test.dart` | launcher icons (dark) | `goldens/launcher_icons_dark.png` |
| `test/system_entry/launcher_icons_golden_test.dart` | launcher icons (light) | `goldens/launcher_icons_light.png` |
| `test/system_entry/share_landed_golden_test.dart` | share landed in the new-chat composer (dark) | `goldens/share_landed_dark.png` |
| `test/system_entry/share_landed_golden_test.dart` | share landed in the new-chat composer (light) | `goldens/share_landed_light.png` |
| `test/terminal/terminal_golden_test.dart` | terminal_actions (dark) | `goldens/terminal_actions_dark.png` |
| `test/terminal/terminal_golden_test.dart` | terminal_actions (light) | `goldens/terminal_actions_light.png` |
| `test/terminal/terminal_golden_test.dart` | terminal_live (dark) | `goldens/terminal_live_dark.png` |
| `test/terminal/terminal_golden_test.dart` | terminal_live (light) | `goldens/terminal_live_light.png` |
| `test/terminal/terminal_golden_test.dart` | terminal_missing (dark) | `goldens/terminal_missing_dark.png` |
| `test/terminal/terminal_golden_test.dart` | terminal_missing (light) | `goldens/terminal_missing_light.png` |
| `test/terminal/terminal_golden_test.dart` | terminal_modifiers (dark) | `goldens/terminal_modifiers_dark.png` |
| `test/terminal/terminal_golden_test.dart` | terminal_modifiers (light) | `goldens/terminal_modifiers_light.png` |
| `test/terminal/terminal_golden_test.dart` | terminal_selection (dark) | `goldens/terminal_selection_dark.png` |
| `test/terminal/terminal_golden_test.dart` | terminal_selection (light) | `goldens/terminal_selection_light.png` |
| `test/terminal/terminal_golden_test.dart` | terminal_tabs_ended (dark) | `goldens/terminal_tabs_ended_dark.png` |
| `test/terminal/terminal_golden_test.dart` | terminal_tabs_ended (light) | `goldens/terminal_tabs_ended_light.png` |
| `test/terminal/terminal_golden_test.dart` | terminal_unsupported (dark) | `goldens/terminal_unsupported_dark.png` |
| `test/terminal/terminal_golden_test.dart` | terminal_unsupported (light) | `goldens/terminal_unsupported_light.png` |
| `test/tiles/feature_tile_test.dart` | goldens (dark) every accent | `goldens/tiles_accents_dark.png` |
| `test/tiles/feature_tile_test.dart` | goldens (dark) every identity hue | `goldens/tiles_identity_dark.png` |
| `test/tiles/feature_tile_test.dart` | goldens (dark) three styles at card, compact and empty-state sizes | `goldens/tiles_dark.png` |
| `test/tiles/feature_tile_test.dart` | goldens (light) every accent | `goldens/tiles_accents_light.png` |
| `test/tiles/feature_tile_test.dart` | goldens (light) every identity hue | `goldens/tiles_identity_light.png` |
| `test/tiles/feature_tile_test.dart` | goldens (light) three styles at card, compact and empty-state sizes | `goldens/tiles_light.png` |
| `test/tiles/tile_style_picker_test.dart` | golden (dark) | `goldens/tile_style_picker_dark.png` |
| `test/tiles/tile_style_picker_test.dart` | golden (light) | `goldens/tile_style_picker_light.png` |
| `test/ui_config/widgets_test.dart` | ui_config_issues_sheet (dark) | `goldens/ui_config_issues_sheet_dark.png` |
| `test/ui_config/widgets_test.dart` | ui_config_issues_sheet (light) | `goldens/ui_config_issues_sheet_light.png` |
| `test/ui_config/widgets_test.dart` | ui_config_override_sheet (dark) | `goldens/ui_config_override_sheet_dark.png` |
| `test/ui_config/widgets_test.dart` | ui_config_override_sheet (light) | `goldens/ui_config_override_sheet_light.png` |
| `test/ui_config/widgets_test.dart` | ui_config_rows (dark) | `goldens/ui_config_rows_dark.png` |
| `test/ui_config/widgets_test.dart` | ui_config_rows (light) | `goldens/ui_config_rows_light.png` |
| `test/update/update_golden_test.dart` | settings_about_update (dark) | `goldens/settings_about_update_dark.png` |
| `test/update/update_golden_test.dart` | settings_about_update (light) | `goldens/settings_about_update_light.png` |
| `test/update/update_golden_test.dart` | update_sheet (dark) | `goldens/update_sheet_dark.png` |
| `test/update/update_golden_test.dart` | update_sheet (light) | `goldens/update_sheet_light.png` |
| `test/update/update_golden_test.dart` | update_sheet_downloading (dark) | `goldens/update_sheet_downloading_dark.png` |
| `test/update/update_golden_test.dart` | update_sheet_downloading (light) | `goldens/update_sheet_downloading_light.png` |
| `test/update/update_golden_test.dart` | update_sheet_signature (dark) | `goldens/update_sheet_signature_dark.png` |
| `test/update/update_golden_test.dart` | update_sheet_signature (light) | `goldens/update_sheet_signature_light.png` |
| `test/update/update_golden_test.dart` | update_sheet_star (dark) | `goldens/update_sheet_star_dark.png` |
| `test/update/update_golden_test.dart` | update_sheet_star (light) | `goldens/update_sheet_star_light.png` |
| `test/wallpaper/wallpaper_contrast_test.dart` | golden: preview, bright picture (dark) | `goldens/preview_bright_dark.png` |
| `test/wallpaper/wallpaper_contrast_test.dart` | golden: preview, bright picture (light) | `goldens/preview_bright_light.png` |
| `test/wallpaper/wallpaper_contrast_test.dart` | golden: preview, dark picture (dark) | `goldens/preview_dark_dark.png` |
| `test/wallpaper/wallpaper_contrast_test.dart` | golden: preview, dark picture (light) | `goldens/preview_dark_light.png` |
| `test/wallpaper/wallpaper_editor_test.dart` | the keys sit 12 from the sides, the hint centred; golden | `goldens/editor_light.png` |
| `test/wallpaper/wallpaper_screens_test.dart` | golden: conversation on the bright picture (dark) | `goldens/chat_bright_dark.png` |
| `test/wallpaper/wallpaper_screens_test.dart` | golden: conversation on the bright picture (light) | `goldens/chat_bright_light.png` |
| `test/wallpaper/wallpaper_screens_test.dart` | golden: conversation on the dark picture (dark) | `goldens/chat_dark_dark.png` |
| `test/wallpaper/wallpaper_screens_test.dart` | golden: conversation on the dark picture (light) | `goldens/chat_dark_light.png` |
| `test/wallpaper/wallpaper_screens_test.dart` | golden: the drawer over the wallpaper (dark) | `goldens/drawer_dark.png` |
| `test/wallpaper/wallpaper_screens_test.dart` | golden: the drawer over the wallpaper (light) | `goldens/drawer_light.png` |
| `test/wallpaper/wallpaper_screens_test.dart` | golden: 首页 (a new chat) on the bright picture (light) | `goldens/home_bright_light.png` |
| `test/wallpaper/wallpaper_screens_test.dart` | golden: 首页 (a new chat) on the dark picture (dark) | `goldens/home_dark_dark.png` |
| `test/web/web_mode_test.dart` | the conversation follows across modes the handle sheet (en) | `goldens/en_web_handle_sheet_light.png` |
| `test/workspace/workspace_golden_test.dart` | directory_browser (dark) | `goldens/directory_browser_dark.png` |
| `test/workspace/workspace_golden_test.dart` | directory_browser (light) | `goldens/directory_browser_light.png` |
| `test/workspace/workspace_golden_test.dart` | directory_locations (dark) | `goldens/directory_locations_dark.png` |
| `test/workspace/workspace_golden_test.dart` | directory_locations (light) | `goldens/directory_locations_light.png` |
| `test/workspace/workspace_golden_test.dart` | drawer_workspace (dark) | `goldens/drawer_workspace_dark.png` |
| `test/workspace/workspace_golden_test.dart` | drawer_workspace (light) | `goldens/drawer_workspace_light.png` |
| `test/workspace/workspace_golden_test.dart` | workspace_actions (dark) | `goldens/workspace_actions_dark.png` |
| `test/workspace/workspace_golden_test.dart` | workspace_actions (light) | `goldens/workspace_actions_light.png` |
| `test/workspace/workspace_golden_test.dart` | workspace_sheet (dark) | `goldens/workspace_sheet_dark.png` |
| `test/workspace/workspace_golden_test.dart` | workspace_sheet (light) | `goldens/workspace_sheet_light.png` |
| `test/workspace/workspace_golden_test.dart` | workspaces_page (dark) | `goldens/workspaces_page_dark.png` |
| `test/workspace/workspace_golden_test.dart` | workspaces_page (light) | `goldens/workspaces_page_light.png` |
| `test/workspace/workspace_golden_test.dart` | workspaces_page_empty (dark) | `goldens/workspaces_page_empty_dark.png` |
| `test/workspace/workspace_golden_test.dart` | workspaces_page_empty (light) | `goldens/workspaces_page_empty_light.png` |

## 一期下载路径改名后的像素差异

Windows 全量复测仍有 984 个截图用例，以下 12 张的差异率较一期基线变化。请在 Linux 检查下载文案、分享文件名及二维码区域。

| 测试文件 | 截图基线 | 此前差异率 | 本轮差异率 |
|---|---|---:|---:|
| `test/chat/artifact_golden_test.dart` | `goldens/artifact_preview_dark.png` | 2.21% | 2.34% |
| `test/chat/artifact_golden_test.dart` | `goldens/artifact_preview_light.png` | 2.24% | 2.36% |
| `test/chat/artifact_golden_test.dart` | `goldens/artifact_menu_dark.png` | 1.46% | 1.59% |
| `test/chat/artifact_golden_test.dart` | `goldens/artifact_menu_light.png` | 1.53% | 1.66% |
| `test/diagnostics/diagnostics_export_ui_test.dart` | `goldens/diagnostics_export_sheet_dark.png` | 1.74% | 1.91% |
| `test/diagnostics/diagnostics_export_ui_test.dart` | `goldens/diagnostics_export_sheet_light.png` | 1.67% | 1.83% |
| `test/features/session_export_test.dart` | `goldens/session_export_dark.png` | 1.16% | 1.24% |
| `test/features/session_export_test.dart` | `goldens/session_export_light.png` | 1.16% | 1.24% |
| `test/share_code/share_code_golden_test.dart` | `goldens/share_plugin_qr_dark.png` | 8.49% | 7.88% |
| `test/share_code/share_code_golden_test.dart` | `goldens/share_plugin_qr_light.png` | 8.47% | 7.86% |
| `test/share_code/share_code_golden_test.dart` | `goldens/share_profile_file_dark.png` | 1.71% | 9.33% |
| `test/share_code/share_code_golden_test.dart` | `goldens/share_profile_file_light.png` | 1.67% | 9.31% |

## 新截图（还没有基线）

电脑 AI世界 作为首页的外框、三种断开提示、没配好中转时的引导页，以及 设置 › 界面 的折叠项。这些用例第一次画图，还没有基线文件；渲染脚本会第一次把它们画出来。

| 测试文件 | 用例 | 截图基线 |
|---|---|---|
| `test/phone/pc_view/pc_view_golden_test.dart` | pc_home_starting (dark) | `goldens/pc_home_starting_dark.png` |
| `test/phone/pc_view/pc_view_golden_test.dart` | pc_home_starting (light) | `goldens/pc_home_starting_light.png` |
| `test/phone/pc_view/pc_view_golden_test.dart` | pc_home_loading (dark) | `goldens/pc_home_loading_dark.png` |
| `test/phone/pc_view/pc_view_golden_test.dart` | pc_home_loading (light) | `goldens/pc_home_loading_light.png` |
| `test/phone/pc_view/pc_view_golden_test.dart` | pc_home_frame (dark) | `goldens/pc_home_frame_dark.png` |
| `test/phone/pc_view/pc_view_golden_test.dart` | pc_home_frame (light) | `goldens/pc_home_frame_light.png` |
| `test/phone/pc_view/pc_view_golden_test.dart` | pc_home_relay_down (dark) | `goldens/pc_home_relay_down_dark.png` |
| `test/phone/pc_view/pc_view_golden_test.dart` | pc_home_relay_down (light) | `goldens/pc_home_relay_down_light.png` |
| `test/phone/pc_view/pc_view_golden_test.dart` | pc_home_pc_down (dark) | `goldens/pc_home_pc_down_dark.png` |
| `test/phone/pc_view/pc_view_golden_test.dart` | pc_home_pc_down (light) | `goldens/pc_home_pc_down_light.png` |
| `test/phone/pc_view/pc_view_golden_test.dart` | pc_home_needs_pairing (dark) | `goldens/pc_home_needs_pairing_dark.png` |
| `test/phone/pc_view/pc_view_golden_test.dart` | pc_home_needs_pairing (light) | `goldens/pc_home_needs_pairing_light.png` |
| `test/phone/pc_view/pc_view_golden_test.dart` | pc_home_closed (dark) | `goldens/pc_home_closed_dark.png` |
| `test/phone/pc_view/pc_view_golden_test.dart` | pc_home_closed (light) | `goldens/pc_home_closed_light.png` |
| `test/phone/pc_view/pc_view_golden_test.dart` | pc_setup_guide (dark) | `goldens/pc_setup_guide_dark.png` |
| `test/phone/pc_view/pc_view_golden_test.dart` | pc_setup_guide (light) | `goldens/pc_setup_guide_light.png` |
| `test/settings/interface_home_fold_test.dart` | interface_android (dark) | `goldens/interface_android_dark.png` |
| `test/settings/interface_home_fold_test.dart` | interface_android (light) | `goldens/interface_android_light.png` |
| `test/settings/interface_home_fold_test.dart` | interface_android_fold_open (dark) | `goldens/interface_android_fold_open_dark.png` |
| `test/settings/interface_home_fold_test.dart` | interface_android_fold_open (light) | `goldens/interface_android_fold_open_light.png` |
| `test/onboarding/local_optional_golden_test.dart` | setup_failed_update (dark) | `goldens/setup_failed_update_dark.png` |
| `test/onboarding/local_optional_golden_test.dart` | setup_failed_update (light) | `goldens/setup_failed_update_light.png` |
| `test/onboarding/parallel_setup_golden_test.dart` | setup_status_sheet_failed_update (dark) | `goldens/setup_status_sheet_failed_update_dark.png` |
| `test/onboarding/parallel_setup_golden_test.dart` | setup_status_sheet_failed_update (en) | `goldens/en_setup_status_sheet_failed_update_light.png` |
| `test/onboarding/parallel_setup_golden_test.dart` | setup_status_sheet_failed_update (light) | `goldens/setup_status_sheet_failed_update_light.png` |
