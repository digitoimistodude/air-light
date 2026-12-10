<?php
/**
 * Run Theme Check on a packaged copy of the theme.
 * Usage: wp eval-file bin/theme-check.php <themes-root>, where <themes-root>/air-light is the package.
 *
 * @package air-light
 */

// phpcs:disable WordPress.Security.EscapeOutput.OutputNotEscaped, WordPress.WP.AlternativeFunctions

if ( ! function_exists( 'run_themechecks_against_theme' ) ) {
  require_once WP_PLUGIN_DIR . '/theme-check/checkbase.php';
}

$air_light_root  = rtrim( $args[0], '/' );
$air_light_theme = new WP_Theme( 'air-light', $air_light_root );
$air_light_pass  = run_themechecks_against_theme( $air_light_theme, 'air-light' );

global $themechecks;
foreach ( $themechecks as $air_light_check ) {
  foreach ( (array) $air_light_check->getError() as $air_light_error ) {
    $air_light_line = html_entity_decode( wp_strip_all_tags( $air_light_error ), ENT_QUOTES, 'UTF-8' );

    // Only the verdicts that block or warn, the rest is advice
    if ( preg_match( '/^(REQUIRED|WARNING)/', $air_light_line ) ) {
      echo $air_light_line . "\n";
    }
  }
}

if ( ! $air_light_pass ) {
  WP_CLI::error( 'Theme Check failed' );
}

WP_CLI::success( 'Theme Check passed' );
