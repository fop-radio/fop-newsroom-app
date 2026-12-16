/// Build-time configuration (set with --dart-define in CI).
class Env {
  Env._();

  /// The newsroom gateway (staff sign-in, stories, automatic drafts).
  static const apiBase = String.fromEnvironment('NEWSROOM_API', defaultValue: 'https://newsroom.fopradios.top');

  /// Directus, only used to show images (/assets).
  static const cmsBase = String.fromEnvironment('CMS_BASE_URL', defaultValue: 'https://cms.fopradios.top');

  static const appName = String.fromEnvironment('APP_NAME', defaultValue: 'FOP Newsroom');

  static String asset(String id, {int width = 800}) => '$cmsBase/assets/$id?width=$width&quality=80';
}
