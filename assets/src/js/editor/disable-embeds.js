/**
 * Disable unused embed block variations
 *
 * WordPress includes many embed providers by default.
 * This module hides them all from the inserter, leaving the
 * plain Embed block.
 *
 * @package air-light
 */

/* global wp */

const disableEmbeds = () => {
  // Every variation, so provider names never need listing
  wp.blocks.getBlockVariations('core/embed').forEach((variation) => {
    wp.blocks.unregisterBlockVariation('core/embed', variation.name);
    wp.blocks.registerBlockVariation('core/embed', {
      ...variation,
      scope: ['block', 'transform'],
    });
  });
};

export default disableEmbeds;
