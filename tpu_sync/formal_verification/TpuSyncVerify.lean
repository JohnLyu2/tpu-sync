import TpuSyncVerify.Common.System
import TpuSyncVerify.Common.ModelCheck
import TpuSyncVerify.Common.ListAux
import TpuSyncVerify.Common.Coverage
import TpuSyncVerify.Transfer.Session
import TpuSyncVerify.Transfer.LayerStaging
import TpuSyncVerify.Transfer.Caller
import TpuSyncVerify.Transfer.EndToEnd
import TpuSyncVerify.Transfer.PrefillDecode.Receive
import TpuSyncVerify.Transfer.PrefillDecode.ReceivePoll
import TpuSyncVerify.Transfer.PrefillDecode.Send
import TpuSyncVerify.Transfer.PrefillDecode.Pipeline
import TpuSyncVerify.Transfer.PrefillDecode.LayerStaging
import TpuSyncVerify.Transfer.PrefillDecode.MultiRequest
import TpuSyncVerify.Transfer.PrefillDecode.PeerIsolation
import TpuSyncVerify.Transfer.PrefillDecode.UuidTable
import TpuSyncVerify.Transfer.PrefillDecode.BlockOrdering
import TpuSyncVerify.Transfer.PrefillDecode.PipelineChecks
import TpuSyncVerify.Transfer.PrefillDecode.Pipeline.Coverage
import TpuSyncVerify.Transfer.PrefillDecode.MultiRequestCoverage
import TpuSyncVerify.Transfer.PrefillDecode.Transport
import TpuSyncVerify.Transfer.PrefillDecode.TransportPipeline
import TpuSyncVerify.Transfer.PrefillDecode.UuidMultiRequest
import TpuSyncVerify.Transfer.Reshard.Receive
import TpuSyncVerify.Transfer.Reshard.Send
import TpuSyncVerify.Transfer.Reshard.Pipeline
import TpuSyncVerify.Transfer.Reshard.MultiRequest
import TpuSyncVerify.Transfer.Reshard.Coverage
import TpuSyncVerify.Transfer.Reshard.PoolStaging
import TpuSyncVerify.Transfer.Reshard.Registry
import TpuSyncVerify.Transfer.Reshard.Registry.Coverage
import TpuSyncVerify.Transfer.Reshard.Coordinator
import TpuSyncVerify.Transfer.Reshard.SubPlanChain
import TpuSyncVerify.Transfer.Reshard.ControlPipeline
import TpuSyncVerify.Transfer.Reshard.StagingMultiRequest

/-!
# TpuSyncVerify

Lean 4 models of TPU Sync's KV-cache transfer data paths and machine-checked
proofs about them. This module imports every model; see `README.md` for what is
modelled, the directory layout, and how the C++ is cited.

* `Common` — transition-system core, list lemmas, bounded model checker, branch coverage.
* `Transfer` — `Session` (settle protocol shared by every transfer session),
  `LayerStaging` (`StagingLayerManager` bounded host-layer buffer pool),
  `Caller` (serving engine above `poll_stats()` shared by both transfer paths),
  `EndToEnd` (synchronized-product `poll_stats()` glue connecting `Caller` to both `MultiRequest` pipelines),
  `PrefillDecode/`, `Reshard/`.
-/

namespace TpuSyncVerify

/-- Mechanical axiom gate: fails `lake build` if the proof of any theorem listed
here transitively uses `sorryAx`, `Lean.ofReduceBool`, or a declared `axiom`
beyond Lean's three standard axioms. It covers the listed theorems and what
they depend on, nothing else; the list is the non-trace theorems named in the
"Proved" / "Main theorems" / "Key theorems" columns of `README.md` and
`docs/transfer/*.md`, plus a few helpers and one `decide` replay. Add a new
headline theorem here when you name it in those docs. -/
theorem top_level_axiom_gate : True :=
  -- Shared session & layer-staging primitives
  have _ := @Transfer.Lifecycle.consistent_init
  have _ := @Transfer.Lifecycle.settleLocked_consistent
  have _ := @Transfer.Lifecycle.finishLocked_consistent
  have _ := @Transfer.Lifecycle.finishOnceLocked_consistent
  have _ := @Transfer.Lifecycle.endOpLocked_consistent
  have _ := @Transfer.Lifecycle.beginOp_consistent
  have _ := @Transfer.Lifecycle.finishOnceLocked_decided
  have _ := @Transfer.Lifecycle.Consistent.done_or_draining
  have _ := @Transfer.StagingLayerManager.acquire_inv
  have _ := @Transfer.StagingLayerManager.release_inv
  have _ := @Transfer.StagingLayerManager.releaseAll_inv
  have _ := @Transfer.StagingLayerManager.lookup_not_mem_free
  have _ := @Transfer.StagingLayerManager.release_noop_of_none
  -- Transition-system core, list helpers, and further per-module theorems
  have _ := @Transfer.PrefillDecode.PeerIsolation.grpc_freeWorkers_eq_poolSize
  have _ := @Transfer.PrefillDecode.Pipeline.decodeHbm_quiet
  have _ := @Transfer.PrefillDecode.Pipeline.prefillHbm_quiet
  have _ := @Transfer.PrefillDecode.Pipeline.wroteReleased_eq_false
  have _ := @Transfer.PrefillDecode.Recv.netAccount_frame
  have _ := @Transfer.PrefillDecode.Recv.noPoll_can_settle
  have _ := @Transfer.PrefillDecode.Send.reachable_inv
  have _ := @Transfer.Reshard.Pipeline.handedOff_quiet
  have _ := @Transfer.Reshard.Pipeline.inv_can_handoff
  have _ := @Transfer.Reshard.Pipeline.wroteReleased_eq_false
  have _ := @System.reachable_induction
  have _ := @System.settles_of_rank
  have _ := @all_true_of_countTrue_eq_length
  have _ := @exists_false_lt
  -- Engine caller contract (further)
  have _ := @Transfer.Caller.twoChannel_contract
  have _ := @Transfer.Caller.earlyLoadError_fail_eq_finish
  have _ := @Transfer.Caller.applyRecv_staggered_eq_batch
  have _ := @Transfer.Caller.leakP_absorbing
  have _ := @Transfer.Caller.leakD_absorbing
  have _ := @Transfer.Caller.mwLeakP_absorbing
  have _ := @Transfer.Caller.mwLeakD_absorbing
  -- Prefill-to-decode transfer (further)
  have _ := @Transfer.PrefillDecode.Recv.pollReady_window
  have _ := @Transfer.PrefillDecode.Recv.noPoll_metrics_on_success
  have _ := @Transfer.PrefillDecode.Recv.noPoll_zero_layers_never_succeeds
  have _ := @Transfer.PrefillDecode.Pipeline.attention_safe
  have _ := @Transfer.PrefillDecode.Pipeline.handedOff_quiet
  have _ := @Transfer.PrefillDecode.Pipeline.inv_can_handoff
  have _ := @Transfer.PrefillDecode.Pipeline.Multi.stepT_step
  have _ := @Transfer.PrefillDecode.LayerStaging.step_pipe_steps
  have _ := @Transfer.PrefillDecode.BlockOrdering.BlockPipeline.step_pipe
  have _ := @Transfer.PrefillDecode.PeerIsolation.reachable_inv
  -- Pool resharding (further)
  have _ := @Transfer.Reshard.Recv.rankWaveOrder_iff
  have _ := @Transfer.Reshard.Send.reachable_inv
  have _ := @Transfer.Reshard.Pipeline.reachable_unarmed_safe
  have _ := @Transfer.Reshard.Pipeline.reachable_unarmed_can_settle
  have _ := @Transfer.Reshard.Pipeline.attention_safe
  have _ := @Transfer.Reshard.Pipeline.dstHbm_quiet
  have _ := @Transfer.Reshard.Pipeline.srcHbm_quiet
  have _ := @Transfer.Reshard.Pipeline.system_attention_safe
  have _ := @Transfer.Reshard.Pipeline.system_unarmed_attention_safe
  have _ := @Transfer.Reshard.Coverage.partition_reconstructs_block
  have _ := @Transfer.Reshard.Coverage.CoveragePipeline.step_pipe
  have _ := @Transfer.Reshard.Coverage.CoveragePipeline.reachable_safe
  have _ := @Transfer.Reshard.PoolStaging.allocateMissing_slot_sum
  have _ := @Transfer.Reshard.Registry.abandonClaim_preserves_when_other_owner_present
  have _ := @Transfer.Reshard.Registry.purgeExpiredAll_inv
  have _ := @Transfer.resolveNumStagingLayers_bounds
  have _ := @Transfer.checkAllLayersHaveHostBuffers_iff
  have _ := @Transfer.checkAllLayersHaveHostBuffers_of_resolve
  have _ := @Transfer.StagingLayerManager.lookup_injective
  have _ := @Transfer.StagingLayerManager.lookup_lt
  have _ := @Transfer.StagingLayerManager.acquire_idempotent
  have _ := @Transfer.StagingLayerManager.releaseAll_numFree
  have _ := @Transfer.StagingLayerManager.doShutdown_release
  have _ := @Transfer.StagingLayerManager.shutdown_cancels
  have _ := @Transfer.StagingLayerManager.trace_staging_layer_manager_test_parity
  -- Engine & NUMA caller contract
  have _ := @Transfer.Caller.contract_safe
  have _ := @Transfer.Caller.mw_contract_safe
  have _ := @Transfer.Caller.numa_settledCounts_safe
  have _ := @Transfer.Caller.numa_settledCounts_maps_clean
  have _ := @Transfer.Caller.applyRecv_eager_eq_latched
  have _ := @Transfer.Caller.earlyLoadError_fail_holds_blocks
  have _ := @Transfer.Caller.mw_earlyLoadError_fail_holds_blocks
  -- Prefill-to-decode transfer
  have _ := @Transfer.PrefillDecode.Recv.reachable_safe
  have _ := @Transfer.PrefillDecode.Recv.reachable_can_settle
  have _ := @Transfer.PrefillDecode.Recv.reachable_callbackFinishes
  have _ := @Transfer.PrefillDecode.Recv.noPoll_safe
  have _ := @Transfer.PrefillDecode.Send.reachable_safe
  have _ := @Transfer.PrefillDecode.Send.reachable_can_settle
  have _ := @Transfer.PrefillDecode.Pipeline.reachable_safe
  have _ := @Transfer.PrefillDecode.Pipeline.reachable_unregistered_safe
  have _ := @Transfer.PrefillDecode.Pipeline.reachable_can_settle
  have _ := @Transfer.PrefillDecode.Pipeline.system_data_correct
  have _ := @Transfer.PrefillDecode.Pipeline.system_attention_safe
  have _ := @Transfer.PrefillDecode.Pipeline.system_progress
  have _ := @Transfer.PrefillDecode.LayerStaging.reachable_safe
  have _ := @Transfer.PrefillDecode.LayerStaging.reachable_unregistered_safe
  have _ := @Transfer.PrefillDecode.LayerStaging.reachable_can_settle
  have _ := @Transfer.PrefillDecode.LayerStaging.reachable_unregistered_can_settle
  have _ := @Transfer.PrefillDecode.LayerStaging.sendLookupStagingSlot_active
  have _ := @Transfer.PrefillDecode.LayerStaging.recvLookupStagingSlot_active
  have _ := @Transfer.PrefillDecode.LayerStaging.sendLookupStagingSlot_injective
  have _ := @Transfer.PrefillDecode.LayerStaging.recvLookupStagingSlot_injective
  have _ := @Transfer.PrefillDecode.LayerStaging.no_slots_cannot_publish_ok
  have _ := @Transfer.PrefillDecode.LayerStaging.exists_complete_trace
  have _ := @Transfer.PrefillDecode.BlockOrdering.validateRegistration_iff
  have _ := @Transfer.PrefillDecode.BlockOrdering.validateRequestedBlocks_iff
  have _ := @Transfer.PrefillDecode.BlockOrdering.execCoalesced_buildCoalescedSpec.{0}
  have _ := @Transfer.PrefillDecode.BlockOrdering.landStage_get_requested
  have _ := @Transfer.PrefillDecode.BlockOrdering.h2dStage_get_requested
  have _ := @Transfer.PrefillDecode.BlockOrdering.BlockPipeline.reachable_safe
  have _ := @Transfer.PrefillDecode.UuidTable.reachable_inv
  have _ := @Transfer.PrefillDecode.UuidTable.active_send_preserved
  have _ := @Transfer.PrefillDecode.UuidTable.active_recv_preserved
  have _ := @Transfer.PrefillDecode.UuidMultiRequest.uuidMulti_slot_conservation
  have _ := @Transfer.PrefillDecode.UuidMultiRequest.uuidMulti_handshake_safe
  have _ := @Transfer.PrefillDecode.UuidMultiRequest.uuidMulti_active_recv_preserved
  have _ := @Transfer.PrefillDecode.UuidMultiRequest.uuidMulti_active_send_preserved
  have _ := @Transfer.PrefillDecode.UuidMultiRequest.uuidMulti_data_correct
  have _ := @Transfer.PrefillDecode.UuidMultiRequest.uuidMulti_doneRecving_sound
  have _ := @Transfer.PrefillDecode.UuidMultiRequest.uuidMulti_doneSending_sound
  have _ := @Transfer.PrefillDecode.UuidMultiRequest.uuidMulti_send_published_ok
  have _ := @Transfer.PrefillDecode.UuidMultiRequest.uuidMulti_attention_safe
  have _ := @Transfer.PrefillDecode.UuidMultiRequest.uuidMulti_recv_progress
  have _ := @Transfer.PrefillDecode.UuidMultiRequest.uuidMulti_progress
  have _ := @Transfer.PrefillDecode.Transport.reachable_safe
  have _ := @Transfer.PrefillDecode.TransportPipeline.step_pipe_stutter
  have _ := @Transfer.PrefillDecode.TransportPipeline.reachable_pipe
  have _ := @Transfer.PrefillDecode.TransportPipeline.reachable_safe
  have _ := @Transfer.PrefillDecode.TransportPipeline.reachable_unregistered_safe
  have _ := @Transfer.PrefillDecode.TransportPipeline.attention_safe
  have _ := @Transfer.PrefillDecode.TransportPipeline.attention_safe_unregistered
  have _ := @Transfer.PrefillDecode.TransportPipeline.reachable_can_settle
  have _ := @Transfer.PrefillDecode.TransportPipeline.reachable_unregistered_can_settle
  have _ := @Transfer.PrefillDecode.TransportPipeline.reachable_can_handoff
  have _ := @Transfer.PrefillDecode.TransportPipeline.reachable_noOpLeak
  have _ := @Transfer.PrefillDecode.PeerIsolation.reachable_safe
  have _ := @Transfer.PrefillDecode.PeerIsolation.tcp_healthy_blocked_when_pool_full
  have _ := @Transfer.PrefillDecode.PeerIsolation.grpc_healthy_can_complete
  -- Pool resharding
  have _ := @Transfer.Reshard.Recv.reachable_safe
  have _ := @Transfer.Reshard.Recv.reachable_can_settle
  have _ := @Transfer.Reshard.Send.reachable_safe
  have _ := @Transfer.Reshard.Send.reachable_can_settle
  have _ := @Transfer.Reshard.Pipeline.reachable_safe
  have _ := @Transfer.Reshard.Pipeline.reachable_can_settle
  have _ := @Transfer.Reshard.Pipeline.system_data_correct
  have _ := @Transfer.Reshard.Pipeline.system_unarmed_data_correct
  have _ := @Transfer.Reshard.Pipeline.system_progress
  have _ := @Transfer.Reshard.Pipeline.system_unarmed_progress
  have _ := @Transfer.Reshard.Coverage.partition_reconstructs_perm
  have _ := @Transfer.Reshard.Coverage.stream_count_matches
  have _ := @Transfer.Reshard.Coverage.senderStreams_pos_iff
  have _ := @Transfer.Reshard.PoolStaging.reachable_reserveBeforeLease_safe
  have _ := @Transfer.Reshard.PoolStaging.acquireLease_idempotent
  have _ := @Transfer.Reshard.PoolStaging.no_slot_aliasing_between_distinct_uuids
  have _ := @Transfer.Reshard.Registry.reachable_safe
  have _ := @Transfer.Reshard.Registry.complete_retires_iff_all_claimed_voted
  have _ := @Transfer.Reshard.Registry.tombstone_blocks_register_and_claim
  have _ := @Transfer.Reshard.Registry.claimed_blocks_register_and_cancel
  have _ := @Transfer.Reshard.Coordinator.reachable_coord_inv
  have _ := @Transfer.Reshard.Coordinator.no_push_before_all_armed
  have _ := @Transfer.Reshard.Coordinator.claimed_while_arming
  have _ := @Transfer.Reshard.SubPlanChain.subPlanUuid_zero
  have _ := @Transfer.Reshard.SubPlanChain.subPlanUuid_pos_of_pos
  have _ := @Transfer.Reshard.SubPlanChain.planSubTransfers_no_aliased_window_split
  have _ := @Transfer.Reshard.SubPlanChain.reachable_worker_safe
  have _ := @Transfer.Reshard.SubPlanChain.reachable_sweepWaitsForOpen_safe
  have _ := @Transfer.Reshard.SubPlanChain.reachable_coordChain_safe
  have _ := @Transfer.Reshard.ControlPipeline.coordPipe_no_unarmed_push
  have _ := @Transfer.Reshard.ControlPipeline.coordPipe_all_armed_and_claimed_while_dispatching
  have _ := @Transfer.Reshard.ControlPipeline.coordPipe_one_window_staged
  have _ := @Transfer.Reshard.ControlPipeline.coordPipe_data_correct
  have _ := @Transfer.Reshard.ControlPipeline.coordPipe_attention_safe
  have _ := @Transfer.Reshard.ControlPipeline.workerPipe_restricted_done_all_windows_good
  have _ := @Transfer.Reshard.ControlPipeline.workerPipe_waitOpen_done_all_windows_good
  have _ := @Transfer.Reshard.ControlPipeline.workerPipe_restricted_attention_safe
  have _ := @Transfer.Reshard.ControlPipeline.workerPipe_waitOpen_attention_safe
  have _ := @Transfer.Reshard.StagingMultiRequest.regState_reachable_arenaInv
  have _ := @Transfer.Reshard.StagingMultiRequest.stagingMulti_slot_conservation
  have _ := @Transfer.Reshard.StagingMultiRequest.stagingMulti_live_transfers_hold_leases
  have _ := @Transfer.Reshard.StagingMultiRequest.stagingMulti_no_slot_aliasing
  have _ := @Transfer.Reshard.StagingMultiRequest.stagingMulti_data_correct
  have _ := @Transfer.Reshard.StagingMultiRequest.stagingMulti_attention_safe
  have _ := @Transfer.Reshard.StagingMultiRequest.stagingMulti_progress
  -- End-to-end poll_stats() composition
  have _ := @Transfer.EndToEnd.PrefillDecode.endToEnd_decoding_data_correct
  have _ := @Transfer.EndToEnd.PrefillDecode.endToEnd_decoding_attention_safe
  have _ := @Transfer.EndToEnd.PrefillDecode.endToEnd_hbm_safe
  have _ := @Transfer.EndToEnd.PrefillDecode.endToEnd_progress
  have _ := @Transfer.EndToEnd.Reshard.endToEnd_decoding_data_correct
  have _ := @Transfer.EndToEnd.Reshard.endToEnd_unarmed_decoding_data_correct
  have _ := @Transfer.EndToEnd.Reshard.endToEnd_decoding_attention_safe
  have _ := @Transfer.EndToEnd.Reshard.endToEnd_unarmed_decoding_attention_safe
  have _ := @Transfer.EndToEnd.Reshard.endToEnd_hbm_safe
  have _ := @Transfer.EndToEnd.Reshard.endToEnd_unarmed_hbm_safe
  have _ := @Transfer.EndToEnd.Reshard.endToEnd_progress
  have _ := @Transfer.EndToEnd.Reshard.endToEnd_unarmed_progress
  True.intro

/--
info: 'TpuSyncVerify.top_level_axiom_gate' depends on axioms: [propext, Classical.choice, Quot.sound]
-/
#guard_msgs in
#print axioms top_level_axiom_gate

end TpuSyncVerify
