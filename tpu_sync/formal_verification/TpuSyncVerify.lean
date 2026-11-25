import TpuSyncVerify.Common.System
import TpuSyncVerify.Common.ModelCheck
import TpuSyncVerify.Common.ListAux
import TpuSyncVerify.Common.Coverage
import TpuSyncVerify.Transfer.Session
import TpuSyncVerify.Transfer.LayerStaging
import TpuSyncVerify.Transfer.Caller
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

/-!
# TpuSyncVerify

Lean 4 models of TPU Sync's KV-cache transfer data paths and machine-checked
proofs about them. This module imports every model; see `README.md` for what is
modelled, the directory layout, and how the C++ is cited.

* `Common` — transition-system core, list lemmas, bounded model checker, branch coverage.
* `Transfer` — `Session` (settle protocol shared by every transfer session),
  `LayerStaging` (`StagingLayerManager` bounded host-layer buffer pool),
  `Caller` (serving engine above `poll_stats()` shared by both transfer paths),
  `PrefillDecode/`, `Reshard/`.
-/

namespace TpuSyncVerify

/-- Mechanical axiom gate over the corpus's top-level theorems: fails `lake build`
if any proof transitively introduces `sorryAx`, `Lean.ofReduceBool`, or a
declared `axiom` beyond Lean's three standard axioms. -/
theorem top_level_axiom_gate : True :=
  have _ := @Transfer.resolveNumStagingLayers_bounds
  have _ := @Transfer.Caller.contract_safe
  have _ := @Transfer.Caller.mw_contract_safe
  have _ := @Transfer.Caller.numa_settledCounts_safe
  have _ := @Transfer.PrefillDecode.Recv.reachable_safe
  have _ := @Transfer.PrefillDecode.Recv.reachable_can_settle
  have _ := @Transfer.PrefillDecode.Recv.reachable_callbackFinishes
  have _ := @Transfer.PrefillDecode.Recv.noPoll_safe
  have _ := @Transfer.PrefillDecode.Send.reachable_safe
  have _ := @Transfer.PrefillDecode.Send.reachable_can_settle
  have _ := @Transfer.PrefillDecode.Pipeline.reachable_safe
  have _ := @Transfer.PrefillDecode.Pipeline.reachable_can_settle
  have _ := @Transfer.PrefillDecode.Pipeline.system_data_correct
  have _ := @Transfer.PrefillDecode.Pipeline.system_progress
  have _ := @Transfer.PrefillDecode.LayerStaging.reachable_safe
  have _ := @Transfer.PrefillDecode.LayerStaging.reachable_can_settle
  have _ := @Transfer.PrefillDecode.LayerStaging.no_slots_cannot_publish_ok
  have _ := @Transfer.PrefillDecode.LayerStaging.exists_complete_trace
  have _ := @Transfer.PrefillDecode.BlockOrdering.BlockPipeline.reachable_safe
  have _ := @Transfer.PrefillDecode.UuidTable.reachable_inv
  have _ := @Transfer.PrefillDecode.Transport.reachable_safe
  have _ := @Transfer.PrefillDecode.PeerIsolation.tcp_healthy_blocked_when_pool_full
  have _ := @Transfer.PrefillDecode.PeerIsolation.grpc_healthy_can_complete
  have _ := @Transfer.Reshard.Recv.reachable_safe
  have _ := @Transfer.Reshard.Recv.reachable_can_settle
  have _ := @Transfer.Reshard.Send.reachable_safe
  have _ := @Transfer.Reshard.Send.reachable_can_settle
  have _ := @Transfer.Reshard.Pipeline.reachable_safe
  have _ := @Transfer.Reshard.Pipeline.reachable_can_settle
  have _ := @Transfer.Reshard.Pipeline.system_data_correct
  have _ := @Transfer.Reshard.Pipeline.system_progress
  have _ := @Transfer.Reshard.Coverage.partition_reconstructs_perm
  have _ := @Transfer.Reshard.PoolStaging.reachable_reserveBeforeLease_safe
  have _ := @Transfer.Reshard.Registry.reachable_safe
  have _ := @Transfer.Reshard.Coordinator.reachable_coord_inv
  have _ := @Transfer.Reshard.SubPlanChain.planSubTransfers_no_aliased_window_split
  have _ := @Transfer.Reshard.SubPlanChain.reachable_worker_safe
  have _ := @Transfer.Reshard.SubPlanChain.reachable_sweepWaitsForOpen_safe
  have _ := @Transfer.Reshard.SubPlanChain.reachable_coordChain_safe
  True.intro

/--
info: 'TpuSyncVerify.top_level_axiom_gate' depends on axioms: [propext, Classical.choice, Quot.sound]
-/
#guard_msgs in
#print axioms top_level_axiom_gate

end TpuSyncVerify
