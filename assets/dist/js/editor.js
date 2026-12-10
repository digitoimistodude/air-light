!function(){let o=[];wp.domReady(()=>{o.forEach(({blockName:o,variation:e})=>{wp.blocks.registerBlockVariation(o,e)})}),wp.domReady(()=>{wp.blocks.getBlockVariations("core/embed").forEach(o=>{wp.blocks.unregisterBlockVariation("core/embed",o.name),wp.blocks.registerBlockVariation("core/embed",{...o,scope:["block","transform"]})})})}();
//# sourceMappingURL=editor.js.map
